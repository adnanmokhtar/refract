---
name: forms
description: "Pattern: forms. Use when a form is added or fixed: one library, one schema, server codes on fields, errors that clear, pending state, double send, multi-step, labels, autocomplete, paste."
kind: ai-pattern
pack: frontend
---

# Pattern: Forms

> **Hard rule:** one form library per repo, one schema per form. Server error **codes**, not English text, go to fields. Every input has a label; every error is tied to its input. Submit shows it is working and cannot send twice. The server validates again.

One search box or filter: plain state is fine. Otherwise cite the schema, the API's input shape and the list of error codes.

## The form

```tsx
export function ProductForm() {
  const { t } = useI18n();
  const { register, handleSubmit, setError, formState: { errors, isSubmitting } } = useForm<ProductInput>({
    resolver: zodResolver(productSchema), mode: 'onBlur', defaultValues: { stock: 0 },
  });

  const onSubmit = handleSubmit(async (values) => {
    try {
      await api.createProduct(values);
      toast.success(t('products.created'));
    } catch (err) {
      if (!isApiError(err) || !err.fieldErrors?.length) return setError('root', { message: t('errors.generic') });
      for (const fe of err.fieldErrors) {
        // a path ('items[0].quantity'), not a key: `keyof` compiles and loses nested errors
        setError(fe.field as FieldPath<ProductInput>, { type: 'server', message: t(`products.errors.${fe.code}`, fe.meta ?? {}) });
      }
    }
  });

  return (
    <form onSubmit={onSubmit} noValidate aria-busy={isSubmitting}>
      <label htmlFor="name">{t('products.form.name')}</label>
      <input id="name" required {...register('name')} aria-invalid={!!errors.name}
        aria-describedby={errors.name ? 'name-error' : undefined} />
      {errors.name && <p id="name-error" role="alert">{errors.name.message}</p>}
      {errors.root && <p role="alert">{errors.root.message}</p>}
      <button type="submit" disabled={isSubmitting}>{t(isSubmitting ? 'common.saving' : 'common.save')}</button>
    </form>
  );
}
```

`register` brings its own `onChange`. A second `onChange` on the element replaces it and the form never hears the field: pass yours inside `register('sku', { onChange })`.

| Stack | Library |
|---|---|
| React | `react-hook-form` + `zod` |
| Vue | `vee-validate` + `zod` |
| Angular | Reactive Forms, typed |
| Svelte | `sveltekit-superforms` |
| Solid | `@modular-forms/solid` |

The one already in the repo wins over this table.

## Behaviour

- Check on leaving the field, not on each key. A check that asks the server waits 300 ms or more and cancels the older one.
- Submit is disabled while sending, **not** while invalid: let the user press, show all errors, focus the first.
- Never clear what was typed after a failure.
- Leaving with unsaved changes asks first.
- Money, orders and messages send a key made once per form, so a retry does not create two.
- A server error goes away when the user edits **that field**. Watch the value in the shared field component: a custom select or date picker sends no DOM `input` event.
- A number, date or empty value is turned into the API's type in the schema, not by hand.

## The server's error shape

Read it from the API's contract or one real 422; never guess. Usual row: `{ field, code, message, meta? }`. `message` is for developers: show the translated code, filled from `meta`. The rows sit in different places (`data.fieldErrors`, or `errors` in Problem Details): unwrap once, in the HTTP client. A wrong place gives `undefined`, and every field error is lost with no sign.

## Several steps

One form state for a short flow; a route per step when steps stand alone; a server draft when the user may return tomorrow. Do not ask twice for the same thing in one sitting (SC 3.3.7): fill it, or let them choose it.

## Accessibility

- A real label; a placeholder is not one. `required` on real inputs, `aria-required` only on built ones.
- `autocomplete` on known fields: `email`, `name`, `tel`, `street-address`, `current-password`, `new-password`, `one-time-code` (SC 1.3.5).
- Paste and password managers work (SC 3.3.8). Six one-letter boxes must take a pasted code; one input with `inputmode="numeric"` is simpler.

## Tests

The schema refuses bad input; an empty submit shows the error on the field; a server code lands on its field and clears on edit; two quick presses send one request.
