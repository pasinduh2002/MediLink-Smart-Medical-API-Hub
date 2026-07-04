type ServiceKey = 'snapshot' | 'patients' | 'labs' | 'pharmacy';

type ResultState = 'empty' | 'loading' | 'loaded' | 'error';

interface ServiceConfig {
  buttonId: string;
  outputId: string;
  endpoint: string;
  label: string;
}

const body = document.body;
const toast = document.getElementById('toast') as HTMLDivElement | null;
const healthStatus = document.getElementById('healthStatus') as HTMLDivElement | null;
const clock = document.getElementById('clock') as HTMLSpanElement | null;
const syncAllBtn = document.getElementById('syncAllBtn') as HTMLButtonElement | null;
const healthBtn = document.getElementById('healthBtn') as HTMLButtonElement | null;

const apiBaseUrl = body.dataset.apiBase?.trim() || (window.location.hostname === 'localhost' || window.location.protocol === 'file:'
  ? 'http://localhost:9090'
  : window.location.origin);

const services: Record<ServiceKey, ServiceConfig> = {
  snapshot: {
    buttonId: 'btn-snapshot',
    outputId: 'snapshotResult',
    endpoint: '/api/snapshot',
    label: 'Database snapshot'
  },
  patients: {
    buttonId: 'btn-patient',
    outputId: 'patientResult',
    endpoint: '/api/hub/patients',
    label: 'Patients'
  },
  labs: {
    buttonId: 'btn-lab',
    outputId: 'labResult',
    endpoint: '/api/hub/labs',
    label: 'Labs'
  },
  pharmacy: {
    buttonId: 'btn-pharmacy',
    outputId: 'pharmacyResult',
    endpoint: '/api/hub/pharmacy',
    label: 'Pharmacy'
  }
};

function getElement<T extends HTMLElement>(id: string): T {
  const element = document.getElementById(id);
  if (!element) {
    throw new Error(`Missing element: ${id}`);
  }
  return element as T;
}

function showToast(message: string, tone: 'info' | 'success' | 'error' = 'info'): void {
  if (!toast) {
    return;
  }

  toast.textContent = message;
  toast.className = `toast show ${tone}`;

  window.clearTimeout(showToastTimer);
  showToastTimer = window.setTimeout(() => {
    if (toast) {
      toast.className = 'toast';
    }
  }, 2800);
}

let showToastTimer = 0;

function setResultState(output: HTMLElement, state: ResultState): void {
  output.dataset.state = state;
}

function formatResult(value: unknown): string {
  if (typeof value === 'string') {
    return value;
  }

  return JSON.stringify(value, null, 2);
}

function setButtonBusy(button: HTMLButtonElement, busy: boolean): void {
  button.disabled = busy;
  button.setAttribute('aria-busy', String(busy));
}

async function fetchAndRender(url: string, button: HTMLButtonElement, output: HTMLElement, loadingLabel: string): Promise<void> {
  const emptyState = output.dataset.empty || 'No data loaded yet.';

  setButtonBusy(button, true);
  output.textContent = `${loadingLabel}...`;
  setResultState(output, 'loading');
  showToast(`Loading ${loadingLabel.toLowerCase()}...`);

  try {
    const response = await fetch(url, { headers: { Accept: 'application/json, text/plain' } });
    if (!response.ok) {
      throw new Error(`Request failed: ${response.status} ${response.statusText}`.trim());
    }

    const contentType = response.headers.get('content-type') || '';
    const payload = contentType.includes('application/json') ? await response.json() : await response.text();
    const rendered = formatResult(payload);

    output.textContent = rendered || emptyState;
    setResultState(output, rendered ? 'loaded' : 'empty');
    showToast(`${loadingLabel} loaded successfully`, 'success');
  } catch (error) {
    const message = error instanceof Error ? error.message : 'Unknown error';
    output.textContent = message;
    setResultState(output, 'error');
    showToast(message, 'error');
  } finally {
    if (!output.textContent) {
      output.textContent = emptyState;
      setResultState(output, 'empty');
    }

    setButtonBusy(button, false);
  }
}

async function refreshHealth(): Promise<void> {
  if (!healthStatus) {
    return;
  }

  healthStatus.textContent = 'Checking gateway...';

  try {
    const response = await fetch(`${apiBaseUrl}/api/health`, { headers: { Accept: 'text/plain' } });
    if (!response.ok) {
      throw new Error(`Gateway error: ${response.status}`);
    }

    const message = await response.text();
    healthStatus.textContent = message.length > 48 ? 'Gateway online' : message;
    showToast('Gateway health confirmed', 'success');
  } catch (error) {
    healthStatus.textContent = 'Offline or unreachable';
    const message = error instanceof Error ? error.message : 'Health check failed';
    showToast(message, 'error');
  }
}

function updateClock(): void {
  if (!clock) {
    return;
  }

  clock.textContent = new Intl.DateTimeFormat('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit'
  }).format(new Date());
}

function bindService(serviceKey: ServiceKey): void {
  const config = services[serviceKey];
  const button = getElement<HTMLButtonElement>(config.buttonId);
  const output = getElement<HTMLElement>(config.outputId);

  button.addEventListener('click', () => {
    void fetchAndRender(`${apiBaseUrl}${config.endpoint}`, button, output, config.label);
  });
}

function syncAll(): void {
  void Promise.all([
    fetchAndRender(`${apiBaseUrl}${services.snapshot.endpoint}`, getElement<HTMLButtonElement>(services.snapshot.buttonId), getElement<HTMLElement>(services.snapshot.outputId), services.snapshot.label),
    fetchAndRender(`${apiBaseUrl}${services.patients.endpoint}`, getElement<HTMLButtonElement>(services.patients.buttonId), getElement<HTMLElement>(services.patients.outputId), services.patients.label),
    fetchAndRender(`${apiBaseUrl}${services.labs.endpoint}`, getElement<HTMLButtonElement>(services.labs.buttonId), getElement<HTMLElement>(services.labs.outputId), services.labs.label),
    fetchAndRender(`${apiBaseUrl}${services.pharmacy.endpoint}`, getElement<HTMLButtonElement>(services.pharmacy.buttonId), getElement<HTMLElement>(services.pharmacy.outputId), services.pharmacy.label)
  ]);
}

bindService('snapshot');

bindService('patients');
bindService('labs');
bindService('pharmacy');

if (syncAllBtn) {
  syncAllBtn.addEventListener('click', () => {
    syncAll();
  });
}

if (healthBtn) {
  healthBtn.addEventListener('click', () => {
    void refreshHealth();
  });
}

updateClock();
window.setInterval(updateClock, 1000);
void refreshHealth();

export {};
