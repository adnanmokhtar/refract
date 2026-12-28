# Kubernetes reference

Pins no version on purpose: upstream keeps about three minors in support and providers have their own windows. **Read versions from the target, never from memory:**

```bash
kubectl version                  # after the context is confirmed
kubectl api-resources            # what this cluster serves
kubectl explain <kind>.<field>   # whether a field exists on this minor
kubeconform -kubernetes-version <minor> <rendered files>   # offline, against the target's schema
```

A manifest with a removed version passes lint and review and fails at apply (`k8s-api-version-scan`). What a workload must hold: `/k8s-generate` § 3.

- **Liveness** never checks a database: one outage would restart every pod.
- **Drain**: `ai/patterns/zero-downtime-deploys.md`.
- `replicas` stays out of the manifest when an autoscaler owns it. Scale on CPU for CPU-bound work, queue depth or request rate for the rest; memory is a poor signal.
- **PodDisruptionBudget** `maxUnavailable: 1`, only at two or more replicas by the autoscaler's floor (`THR-K8S-PROD-FLOOR`). On one replica it blocks every drain.
- **NetworkPolicy**: nothing is denied until a policy exists, and it needs a CNI that enforces it.
- `automountServiceAccountToken: false` unless the app calls the API server.
- `readOnlyRootFilesystem: true` needs an `emptyDir` on `/tmp`.

## The edge

- **The upstream Ingress NGINX project retired in March 2026**: no more fixes, security included (https://kubernetes.io/blog/2026/01/29/ingress-nginx-statement/). Vendors have their own NGINX controllers and `ingressClassName` does not tell them apart: read the controller's image. No replacement is drop-in.
- Annotations belong to one controller; another ignores them silently.
- Gateway API is installed as CRDs, not built in: `kubectl api-resources --api-group=gateway.networking.k8s.io`. A route from another namespace needs the listener's `allowedRoutes`; read `status.parents[].conditions` for `Accepted`, since a refused route fails silently.

**Forbidden**: no requests or no memory limit, `:latest`, root, edits by hand in production, `kubectl exec` as a routine.
