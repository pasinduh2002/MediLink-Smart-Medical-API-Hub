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
const tokenSelect = document.getElementById('tokenSelect') as HTMLSelectElement | null;
const authStatusPill = document.getElementById('authStatusPill') as HTMLSpanElement | null;

const apiBaseUrl = body.dataset.apiBase?.trim() || (window.location.hostname === 'localhost' || window.location.protocol === 'file:'
  ? 'http://localhost:9090/api/v1'
  : window.location.origin + '/api/v1');

const services: Record<ServiceKey, ServiceConfig> = {
  snapshot: {
    buttonId: 'btn-snapshot',
    outputId: 'snapshotResult',
    endpoint: '/snapshot',
    label: 'Database snapshot'
  },
  patients: {
    buttonId: 'btn-patient',
    outputId: 'patientResult',
    endpoint: '/hub/patients',
    label: 'Patients'
  },
  labs: {
    buttonId: 'btn-lab',
    outputId: 'labResult',
    endpoint: '/hub/labs',
    label: 'Labs'
  },
  pharmacy: {
    buttonId: 'btn-pharmacy',
    outputId: 'pharmacyResult',
    endpoint: '/hub/pharmacy',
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

let showToastTimer = 0;

function showToast(message: string, tone: 'info' | 'success' | 'error' = 'info'): void {
  if (!toast) return;
  toast.textContent = message;
  toast.className = `toast show ${tone}`;
  window.clearTimeout(showToastTimer);
  showToastTimer = window.setTimeout(() => {
    if (toast) toast.className = 'toast';
  }, 2800);
}

function setResultState(output: HTMLElement, state: ResultState): void {
  output.dataset.state = state;
}

function formatResult(value: unknown): string {
  if (typeof value === 'string') return value;
  return JSON.stringify(value, null, 2);
}

function setButtonBusy(button: HTMLButtonElement, busy: boolean): void {
  button.disabled = busy;
  button.setAttribute('aria-busy', String(busy));
}

// Security simulation helper
function getAuthHeader(): Record<string, string> {
  if (!tokenSelect) return {};
  const val = tokenSelect.value;
  if (val === 'valid') {
    return { 'Authorization': 'Bearer medilink-jwt-token-example-12345' };
  } else if (val === 'invalid') {
    return { 'Authorization': 'Bearer bad-token' };
  }
  return {};
}

async function fetchAndRender(url: string, button: HTMLButtonElement, output: HTMLElement, loadingLabel: string): Promise<void> {
  const emptyState = output.dataset.empty || 'No data loaded yet.';
  setButtonBusy(button, true);
  output.textContent = `${loadingLabel}...`;
  setResultState(output, 'loading');
  showToast(`Loading ${loadingLabel.toLowerCase()}...`);
  try {
    const headers: Record<string, string> = {
      'Accept': 'application/json, text/plain',
      ...getAuthHeader()
    };
    const response = await fetch(url, { headers });
    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`Request failed: ${response.status} ${response.statusText} - ${errorText}`.trim());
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
  if (!healthStatus) return;
  healthStatus.textContent = 'Checking gateway...';
  try {
    const response = await fetch(`${apiBaseUrl}/health`, { headers: { Accept: 'text/plain' } });
    if (!response.ok) throw new Error(`Gateway error: ${response.status}`);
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
  if (!clock) return;
  clock.textContent = new Intl.DateTimeFormat('en-GB', { hour: '2-digit', minute: '2-digit', second: '2-digit' }).format(new Date());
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

// Token Select listener to update status pill colors and text dynamically
if (tokenSelect && authStatusPill) {
  tokenSelect.addEventListener('change', () => {
    const val = tokenSelect.value;
    if (val === 'valid') {
      authStatusPill.textContent = 'ACTIVE: VALID TOKEN';
      authStatusPill.style.background = 'rgba(74, 212, 192, 0.1)';
      authStatusPill.style.color = 'var(--accent-2)';
      authStatusPill.style.borderColor = 'rgba(74, 212, 192, 0.3)';
    } else if (val === 'invalid') {
      authStatusPill.textContent = 'ACTIVE: INVALID TOKEN';
      authStatusPill.style.background = 'rgba(255, 111, 127, 0.1)';
      authStatusPill.style.color = 'var(--danger)';
      authStatusPill.style.borderColor = 'rgba(255, 111, 127, 0.3)';
    } else {
      authStatusPill.textContent = 'NO TOKEN (PUBLIC ONLY)';
      authStatusPill.style.background = 'rgba(255, 191, 134, 0.1)';
      authStatusPill.style.color = 'var(--accent-3)';
      authStatusPill.style.borderColor = 'rgba(255, 191, 134, 0.3)';
    }
  });
}

bindService('snapshot');
bindService('patients');
bindService('labs');
bindService('pharmacy');

if (syncAllBtn) syncAllBtn.addEventListener('click', () => syncAll());
if (healthBtn) healthBtn.addEventListener('click', () => void refreshHealth());

updateClock();
window.setInterval(updateClock, 1000);
void refreshHealth();

export {};
