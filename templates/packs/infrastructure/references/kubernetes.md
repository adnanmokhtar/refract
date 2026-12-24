# Kubernetes reference

Docs: https://kubernetes.io/docs/ . Removed APIs: https://kubernetes.io/docs/reference/using-api/deprecation-guide/ . This page pins no version on purpose: upstream keeps about three minors in support and providers have their own windows. Replace names and images with the project's.

## Read versions from the target, never from memory

```bash
kubectl version                  # after the context is confirmed
kubectl api-resources            # what this cluster serves
kubectl explain <kind>.<field>   # whether a field exists on this minor
kubeconform -kubernetes-version <minor> <rendered files>   # offline, against the target's schema
```

A manifest with a removed version passes lint and review and fails at apply. `k8s-api-version-scan` checks it.

## Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, labels: { app: api } }
spec:
  replicas: 3                      # leave out when an autoscaler owns it
  strategy: { type: RollingUpdate, rollingUpdate: { maxSurge: 1, maxUnavailable: 0 } }
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      serviceAccountName: api
      automountServiceAccountToken: false   # unless the app calls the API server
      terminationGracePeriodSeconds: 45
      securityContext: { runAsNonRoot: true, runAsUser: 1001, fsGroup: 1001, seccompProfile: { type: RuntimeDefault } }
      topologySpreadConstraints:
        - { maxSkew: 1, topologyKey: topology.kubernetes.io/zone, whenUnsatisfiable: ScheduleAnyway, labelSelector: { matchLabels: { app: api } } }
      containers:
        - name: api
          image: registry.example.com/api@sha256:<digest>
          ports: [{ name: http, containerPort: 3000 }]
          envFrom: [{ configMapRef: { name: api-config } }]
          resources:
            requests: { cpu: 100m, memory: 256Mi }
            limits: { memory: 256Mi }       # equal to the request; no CPU limit
          startupProbe: { httpGet: { path: /health, port: http }, periodSeconds: 5, failureThreshold: 30 }
          readinessProbe: { httpGet: { path: /ready, port: http }, periodSeconds: 5 }
          livenessProbe: { httpGet: { path: /health, port: http }, periodSeconds: 20 }
          lifecycle: { preStop: { sleep: { seconds: 10 } } }
          securityContext: { allowPrivilegeEscalation: false, readOnlyRootFilesystem: true, capabilities: { drop: ["ALL"] } }
          volumeMounts:
            - { name: tmp, mountPath: /tmp }
            - { name: secrets, mountPath: /run/secrets/api, readOnly: true }
      volumes:
        - { name: tmp, emptyDir: {} }
        - { name: secrets, secret: { secretName: api-secrets } }
```

- **Probes**: liveness restarts, readiness removes from traffic, startup holds the other two back. Liveness never checks a database: one outage would restart every pod.
- **Drain**: endpoint removal and SIGTERM start together, hence `preStop`: `ai/patterns/zero-downtime-deploys.md`.

## What goes beside it

- **HorizontalPodAutoscaler**: `min` and `max`; CPU for CPU-bound work, queue depth or request rate for the rest. Memory is a poor signal.
- **PodDisruptionBudget**: `maxUnavailable: 1`, only at two or more replicas by the autoscaler's floor (`THR-K8S-PROD-FLOOR`). On one replica it blocks every drain.
- **NetworkPolicy**: nothing is denied until a policy exists. Default-deny, then allow DNS and the ports used. Needs a CNI that enforces it.
- **ServiceAccount** with the fewest rights. **ResourceQuota** and **LimitRange** per namespace.
- **Secrets**: External Secrets Operator, or Sealed Secrets. Never in git, a ConfigMap or an env literal.
- **Pod Security Admission** label `pod-security.kubernetes.io/enforce` on each namespace.

## The edge

- Use what the cluster already serves.
- **The upstream Ingress NGINX project retired in March 2026**: no more fixes, security included (https://kubernetes.io/blog/2026/01/29/ingress-nginx-statement/). Vendors have their own NGINX controllers and `ingressClassName` does not tell them apart: read the controller's image. No replacement is drop-in.
- `Ingress`: set `ingressClassName` and `pathType`. Annotations belong to one controller; another ignores them silently.
- Gateway API is installed as CRDs, not built in: `kubectl api-resources --api-group=gateway.networking.k8s.io`. The platform owns the `Gateway`, each team its `HTTPRoute`. A route from another namespace needs the listener's `allowedRoutes`; read `status.parents[].conditions` for `Accepted`, since a refused route fails silently.

**Forbidden**: no requests or no memory limit, `:latest`, root, edits by hand in production, `kubectl exec` as a routine.
