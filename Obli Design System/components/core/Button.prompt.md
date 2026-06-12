Sturdy, field-ready action button — amber primary with a near-black label, plus secondary/ghost/danger/dark variants.

```jsx
<Button variant="primary" size="lg" onClick={submit}>Generate RFI</Button>
<Button variant="secondary" iconLeft={<Icon name="plus" />}>Add note</Button>
<Button variant="ghost" size="sm">Cancel</Button>
<Button variant="danger">Mark overdue</Button>
```

- **variant**: `primary` (amber, default), `secondary` (outlined), `ghost`, `danger`, `dark`.
- **size**: `sm` 32px · `md` 40px · `lg` 48px (lg meets the 44px field-glove tap target).
- `block` for full-width; `iconLeft`/`iconRight` accept any node; `disabled` dims to 45%.
