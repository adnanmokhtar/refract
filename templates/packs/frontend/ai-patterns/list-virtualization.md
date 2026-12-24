---
name: list-virtualization
description: "Pattern: list virtualization. Use when a list, table or grid can pass about 100 rows, an endless feed only grows, or scrolling stutters: windowing, row height, keys, focus, row counts for screen readers, and when not to."
kind: ai-pattern
pack: frontend
---

# Pattern: List Virtualization

> **Hard rule:** a list, table or grid that can pass about 100 rows draws only the rows in view and a few around them. Drawing every row of an unbounded list is forbidden.

**The number is a stand-in for DOM nodes.** Count one row's nodes in the inspector and multiply. 40 rows of 40 nodes already need a window; 300 rows of 3 nodes may not. Record the count when you skip.

**Do not window:** a list with a sure small maximum; a page of 20 to 50 rows from the server; text people find with the browser's search, print, copy whole, or that search engines read. Rows outside the window are not in the page. Use server pages, or `content-visibility: auto` with `contain-intrinsic-size`, which keeps rows in the page and skips drawing them.

```tsx
const rows = useVirtualizer({
  count: orders.length,
  getScrollElement: () => scrollRef.current,
  estimateSize: () => 56,
  getItemKey: (i) => orders[i].id,
  overscan: 8,
});

<div ref={scrollRef} role="grid" aria-rowcount={total} tabIndex={0} className="h-[70vh] overflow-auto">
  <div style={{ height: rows.getTotalSize(), position: 'relative' }}>
    {rows.getVirtualItems().map((v) => (
      <OrderRow key={v.key} ref={rows.measureElement} data-index={v.index}
        aria-rowindex={v.index + 1} order={orders[v.index]}
        style={{ position: 'absolute', transform: `translateY(${v.start}px)` }} />
    ))}
  </div>
</div>
```

- **Height:** fixed is simplest. If rows differ, give an estimate and measure each; without measuring, scrolling to a row lands wrong.
- **Key:** the record's id, never the index: the drawn set shifts all the time.
- **Endless feed:** add pages to the data, window the drawing, and fetch the next page when the last drawn row nears the end.
- **Space:** the container has its height before data arrives, with a skeleton the same size.
- **Back button:** restore by row index, not by pixels.
- **Screen reader and keyboard:** roles stay (`grid`, `row`, `listbox`, `option`); say the full count (`aria-rowcount`, or `aria-setsize` and `aria-posinset`); arrow keys scroll a row into view before focus; a focused row that leaves the window keeps focus, or gives it to the container.

## Adapt to the codebase

Use the one the project has: TanStack Virtual (React, Vue, Svelte, Solid), react-window, `vue-virtual-scroller` (`DynamicScroller` for mixed heights), VueUse `useVirtualList`, Angular CDK `cdk-virtual-scroll-viewport` (`itemSize`). Never add a second.

## Detectors (cite-or-halt)

1. **Unbounded map with no window:** `rg -l0 '\.map\(' -g '*.{tsx,jsx,vue,svelte}' src | xargs -0 rg --files-without-match 'virtual|VirtualList|RecycleScroller|cdk-virtual'`, then keep the lists fed by a request with no limit.
2. **Table that draws every row:** `rg -n '<tbody|<DataGrid' src`, then ask where the rows stop.
3. **Endless feed that only grows:** rows added at scroll end, drawn with no window.
4. **Index as key on windowed rows:** `rg -n 'key=\{(index|i)\}|:key="(index|i)"' src`
5. **No height kept:** the container has no height before data arrives.
6. **Lost count or focus:** a windowed `grid` or `listbox` with no full count; focus gone after scrolling.
7. **Long fixed text list** with no `content-visibility`.

## Closure verbs

`report-with-fix` · `halt-handoff` (text for search engines: `rendering-strategy.md`) · `dismiss` (with the node count or the sure maximum).
