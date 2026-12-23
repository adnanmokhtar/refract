// dependency-cruiser config for architectural-diagnosis: cycles on value edges only.
module.exports = { forbidden: [{ name: 'no-circular', severity: 'error', from: {},
    to: { circular: true, dependencyTypesNot: ['type-only'], viaOnly: { dependencyTypesNot: ['type-only'] } } }],
  options: { doNotFollow: { path: 'node_modules' }, tsPreCompilationDeps: true,
    exclude: { path: '(^|/)(test|tests|__tests__|spec|e2e|__mocks__|mocks|fixtures|stories|migrations|seeds|generated)/|\\.(spec|test|e2e-spec|stories)\\.' } } };
