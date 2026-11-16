import { isPagesDemo } from '../../shared/api/demo-config.js';

export async function fetchDemoPoster(url, signal) {
  const response = await fetch(url, {
    headers: { 'ngrok-skip-browser-warning': 'true', Accept: 'image/jpeg, image/png' },
    signal
  });
  if (!response.ok || !/^image\/(jpeg|png)(?:;|$)/i.test(response.headers.get('content-type') || '')) {
    throw new Error('Could not load the event poster.');
  }
  return response.blob();
}

export function mountDemoPosters(root) {
  if (!isPagesDemo()) return { ready: Promise.resolve(), dispose() {} };
  const controller = new AbortController();
  const loaded = new Map();
  const started = new WeakSet();
  let disposed = false;

  function scan() {
    for (const [image, url] of loaded) {
      if (!root.contains(image)) { URL.revokeObjectURL(url); loaded.delete(image); }
    }
    const tasks = [];
    for (const image of root.querySelectorAll('img[data-demo-poster]')) {
      if (started.has(image)) continue;
      started.add(image);
      tasks.push(fetchDemoPoster(image.dataset.demoPoster, controller.signal).then(blob => {
        if (disposed || !root.contains(image)) return;
        const url = URL.createObjectURL(blob);
        loaded.set(image, url);
        image.src = url;
      }).catch(() => { if (!disposed && root.contains(image)) image.alt = 'Poster unavailable'; }));
    }
    return Promise.all(tasks);
  }

  const observer = new MutationObserver(() => { scan(); });
  observer.observe(root, { childList: true, subtree: true });
  const ready = scan();
  return {
    ready,
    dispose() {
      disposed = true;
      controller.abort();
      observer.disconnect();
      for (const url of loaded.values()) URL.revokeObjectURL(url);
      loaded.clear();
    }
  };
}
