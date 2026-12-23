# PHP: Laravel

- **Declaration:** backed `enum XStatus: string { case … }`; spatie state classes
- **Declared edges:** spatie `allowTransition(A::class, B::class)`
- **Writes the script reads:** `$x->status =`, `'status' => 'b'` in `update([...])`
