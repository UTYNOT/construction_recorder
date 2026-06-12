Audio waveform — animated bars while `live`, static seeded bars for a recorded clip.

```jsx
<Waveform live color="var(--red-500)" />        {/* recording */}
<Waveform bars={32} seed={3} />                  {/* saved clip */}
```