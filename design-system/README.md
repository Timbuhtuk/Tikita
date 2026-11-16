# Tikita Storybook

Run `npm install` and `npm run storybook` from this directory. Build static pages with `npm run build-storybook`.

The catalog uses `web.css` from the original website, the active organizer portal's `organizer-web/src/app/styles.css`, and `mobile.css` for Android design specimens. The organizer stories show the same component classes used by the portal. Mobile stories preview native screens as HTML specimens; they do not execute Android views.

## GitHub Pages

Run `powershell -ExecutionPolicy Bypass -File ../scripts/build-demo-pages.ps1` from this directory or the repository root. It assembles the static organizer demo and catalog in the repository's `.demo-pages/`. The catalog is published from the separate public [Tikita-storybook](https://github.com/Timbuhtuk/Tikita-storybook) repository at [timbuhtuk.github.io/Tikita-storybook](https://timbuhtuk.github.io/Tikita-storybook/). The organizer demo has its own Pages repository and URL.
