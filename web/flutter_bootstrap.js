{{flutter_js}}
{{flutter_build_config}}

const base = document.baseURI;
const offlineRelease = document.querySelector('meta[name="logit-offline"]') !== null;
const statusText = document.getElementById('startup-status');

async function prepareOffline() {
  const workerUrl = new URL('service-worker.js', base).href;
  const scope = new URL('./', base).href;
  const installed = await navigator.serviceWorker.getRegistration(scope);
  if (installed?.scope === scope && installed.active?.scriptURL === workerUrl) {
    installed.update().catch(() => {}); // The installed release also works offline.
    return;
  }

  statusText.textContent = 'Preparing Logit for offline use…';
  const registration = await navigator.serviceWorker.register(workerUrl, {
    scope,
    updateViaCache: 'none',
  });
  if (registration.active?.scriptURL === workerUrl) return;
  const worker = registration.installing || registration.waiting;
  if (!worker) throw new Error('Offline installation did not start.');
  await new Promise((resolve, reject) => {
    function check() {
      if (worker.state === 'activated') resolve();
      if (worker.state === 'redundant') reject(new Error('Offline installation failed.'));
    }
    worker.addEventListener('statechange', check);
    check();
  });
}

async function start() {
  if (offlineRelease) {
    try {
      await prepareOffline();
    } catch (error) {
      console.warn('Logit offline setup', error);
      statusText.textContent = 'Offline setup could not finish. Check your connection and available storage.';
      const actions = document.getElementById('startup-actions');
      actions.hidden = false;
      document.getElementById('retry').onclick = () => location.reload();
      await new Promise(resolve => { document.getElementById('continue').onclick = resolve; });
      actions.hidden = true;
    }
  }
  statusText.textContent = 'Loading Logit…';
  window.addEventListener('flutter-first-frame', () => document.getElementById('startup')?.remove(), {once: true});
  await _flutter.loader.load({
    config: offlineRelease ? {
      canvasKitBaseUrl: new URL('canvaskit/', base).href,
      canvasKitVariant: 'full',
      fontFallbackBaseUrl: new URL('fonts/', base).href,
    } : {},
  });
}
start().catch(error => {
  console.error('Logit startup', error);
  statusText.textContent = 'Logit could not start. Reopen the app to try again.';
});
