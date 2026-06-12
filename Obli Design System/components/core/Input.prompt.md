Text input with optional label, leading icon, and hint/error text. Amber focus ring; 44px default height for field use.

```jsx
<Input label="Location" placeholder="Grid C4 / Level 2" iconLeft={<Icon name="map-pin" size={16} />} />
<Input label="Cost impact" error="Required for change events" />
```

- **size**: `sm` 36 · `md` 44 · `lg` 52. Pass `error` to flag invalid; `hint` for helper text.