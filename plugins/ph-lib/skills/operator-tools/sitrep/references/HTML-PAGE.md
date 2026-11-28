# HTML page

One self-contained page per sitrep. Mermaid comes from a CDN; everything else is
inline. The page holds pictures only. The words that decide anything stay in the
chat reply.

## Scaffold

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Sitrep — {{repo}} — {{yyyy-mm-dd hh:mm}}</title>
    <style>
      :root { color-scheme: light dark; --fg: #1c1917; --bg: #fafaf9; --muted: #78716c; --card: #ffffff; --line: #e7e5e4; }
      @media (prefers-color-scheme: dark) {
        :root { --fg: #e7e5e4; --bg: #1c1917; --muted: #a8a29e; --card: #292524; --line: #44403c; }
      }
      body { margin: 0; background: var(--bg); color: var(--fg); font: 16px/1.5 system-ui, sans-serif; }
      main { max-width: 60rem; margin: 0 auto; padding: 2rem 1.5rem; }
      h1 { font-size: 1.25rem; margin: 0 0 1.5rem; }
      figure { margin: 0 0 2rem; padding: 1rem; background: var(--card); border: 1px solid var(--line); border-radius: 8px; }
      figcaption { color: var(--muted); font-size: 0.875rem; margin-top: 0.5rem; }
      img, video { max-width: 100%; height: auto; display: block; }
      .pair { display: grid; grid-template-columns: 1fr 1fr; gap: 1rem; }
    </style>
    <script type="module">
      import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";
      const dark = matchMedia("(prefers-color-scheme: dark)").matches;
      mermaid.initialize({ startOnLoad: true, theme: dark ? "dark" : "neutral" });
    </script>
  </head>
  <body>
    <main>
      <h1>{{one line naming what the pictures are about}}</h1>

      <figure>
        <pre class="mermaid">
flowchart LR
  A[Plain words] --> B[Plain words]
        </pre>
        <figcaption>{{what this diagram shows, one line}}</figcaption>
      </figure>

      <figure>
        <img src="{{file copied into this folder}}" alt="{{what is on screen}}" />
        <figcaption>{{what changed on screen}}</figcaption>
      </figure>

      <figure class="pair">
        <img src="before.png" alt="Before" />
        <img src="after.png" alt="After" />
        <figcaption>{{before and after, one line}}</figcaption>
      </figure>
    </main>
  </body>
</html>
```

## Rules

- One `<figure>` per visual, in the order the reply refers to them. Give each a
  one-line caption so the reply can point to it by name.
- Every `src` is a relative path to a file inside the sitrep folder. Never link a
  file outside it.
- Use `.pair` for before and after, and for options side by side.
- The Mermaid import is the only script. Add no other libraries, fonts, or
  tracking.
