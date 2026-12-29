const TOKEN_KEY = 'fintrack_admin_token';
const EMAIL_KEY = 'fintrack_admin_email';
const API_URL_KEY = 'fintrack_admin_api_url';
const PAGE_SIZE = 25;
const REQUEST_TIMEOUT_MS = 15_000;

let currentOffset = 0;
let totalUsers = 0;
let currentUsers = [];
let activeTab = 'users';
let searchDebounce = null;
let loadSeq = 0;

const $ = (id) => document.getElementById(id);

function defaultApiUrl() {
  const saved = localStorage.getItem(API_URL_KEY);
  if (saved) return saved;
  const configured = window.FINTRACK_CONFIG && window.FINTRACK_CONFIG.apiBaseUrl;
  if (configured) return configured.replace(/\/$/, '');
  return '';
}

function getApiBase() {
  return (localStorage.getItem(API_URL_KEY) || defaultApiUrl()).replace(/\/$/, '');
}

function getToken() {
  return sessionStorage.getItem(TOKEN_KEY) || '';
}

function setSession(token, email, apiBase) {
  sessionStorage.setItem(TOKEN_KEY, token);
  sessionStorage.setItem(EMAIL_KEY, email);
  localStorage.setItem(API_URL_KEY, apiBase.replace(/\/$/, ''));
}

function clearSession() {
  sessionStorage.removeItem(TOKEN_KEY);
  sessionStorage.removeItem(EMAIL_KEY);
}

function showAlert(el, msg) {
  if (!msg) {
    el.classList.add('hidden');
    el.textContent = '';
    return;
  }
  el.textContent = msg;
  el.classList.remove('hidden');
}

function makeEl(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== undefined && text !== null) node.textContent = String(text);
  return node;
}

async function fetchWithTimeout(url, options = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);
  try {
    return await fetch(url, { ...options, signal: controller.signal });
  } catch (err) {
    if (err && err.name === 'AbortError') {
      throw new Error('Request timed out after 15s. Verify the backend URL is reachable and try again.');
    }
    throw new Error('Could not reach the FinTrack backend. Check the Backend API URL and CORS settings.');
  } finally {
    clearTimeout(timer);
  }
}

async function api(path, options = {}, { auth = true, base = getApiBase() } = {}) {
  const headers = { 'Content-Type': 'application/json', ...(options.headers || {}) };
  if (auth) {
    const token = getToken();
    if (token) headers.Authorization = `Bearer ${token}`;
  }
  const res = await fetchWithTimeout(`${base}${path}`, { ...options, headers });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && auth) {
    clearSession();
    showLogin('Your admin session expired. Please sign in again.');
    throw new Error(data.message || 'Session expired.');
  }
  if (!res.ok) {
    throw new Error(data.message || `Request failed (HTTP ${res.status}).`);
  }
  return data;
}

function showLogin(errorMsg = '') {
  $('loginView').classList.remove('hidden');
  $('appView').classList.add('hidden');
  $('apiUrlInput').value = defaultApiUrl();
  showAlert($('loginError'), errorMsg);
}

function showApp() {
  $('loginView').classList.add('hidden');
  $('appView').classList.remove('hidden');
  $('adminIdentity').textContent = sessionStorage.getItem(EMAIL_KEY) || '';
  $('connectedHost').textContent = getApiBase();
  setActiveTab(activeTab);
}

function setActiveTab(tab) {
  activeTab = tab;
  $('tabUsersBtn').classList.toggle('active', tab === 'users');
  $('tabHealthBtn').classList.toggle('active', tab === 'health');
  $('usersSection').classList.toggle('hidden', tab !== 'users');
  $('healthSection').classList.toggle('hidden', tab !== 'health');
  showAlert($('appError'), '');
  showAlert($('appNotice'), '');
  if (tab === 'users') {
    loadDashboard();
  } else {
    loadHealth();
  }
}

function renderUsersSkeleton() {
  const tbody = $('usersTbody');
  tbody.replaceChildren();
  for (let i = 0; i < 4; i++) {
    const tr = makeEl('tr');
    for (let j = 0; j < 7; j++) {
      const td = makeEl('td');
      td.appendChild(makeEl('div', 'skeleton-bar'));
      tr.appendChild(td);
    }
    tbody.appendChild(tr);
  }
}

async function loadDashboard() {
  const seq = ++loadSeq;
  showAlert($('appError'), '');
  renderUsersSkeleton();
  try {
    const search = encodeURIComponent($('searchInput').value.trim());
    const [stats, list] = await Promise.all([
      api('/v1/admin/stats'),
      api(`/v1/admin/users?search=${search}&limit=${PAGE_SIZE}&offset=${currentOffset}`),
    ]);
    if (seq !== loadSeq) return;
    renderStats(stats);
    currentUsers = list.users || [];
    totalUsers = list.total || 0;
    renderUsers(currentUsers);
    renderPagination();
  } catch (err) {
    if (seq !== loadSeq) return;
    showAlert($('appError'), err.message);
    renderUsers([]);
  }
}

function renderStats(s) {
  const items = [
    ['Total Users', s.totalUsers ?? 0],
    ['Verified Emails', s.verifiedEmails ?? 0],
    ['Google Sign-In', s.googleUsers ?? 0],
    ['Accounts', s.totalAccounts ?? 0],
    ['Transactions', s.totalTransactions ?? 0],
    ['Budgets', s.totalBudgets ?? 0],
    ['Goals', s.totalGoals ?? 0],
  ];
  const grid = $('statsGrid');
  grid.replaceChildren();
  for (const [label, val] of items) {
    const card = makeEl('div', 'stat-card');
    card.appendChild(makeEl('div', 'stat-label', label));
    card.appendChild(makeEl('div', 'stat-value', val));
    grid.appendChild(card);
  }
}

function renderUsers(users) {
  const tbody = $('usersTbody');
  tbody.replaceChildren();
  if (!users.length) {
    const tr = makeEl('tr');
    const query = $('searchInput').value.trim();
    const td = makeEl(
      'td',
      'empty-cell',
      query
        ? `No users match "${query}". Try clearing your search filter.`
        : 'No users found yet. Use "+ New User" to create one.',
    );
    td.colSpan = 7;
    tr.appendChild(td);
    tbody.appendChild(tr);
    return;
  }

  for (const u of users) {
    const tr = makeEl('tr');

    const tdUser = makeEl('td');
    tdUser.appendChild(makeEl('strong', '', u.displayName));
    tdUser.appendChild(makeEl('div', 'muted', u.id));
    tr.appendChild(tdUser);

    const tdContact = makeEl('td');
    tdContact.appendChild(makeEl('div', '', u.email || '—'));
    tdContact.appendChild(makeEl('div', 'muted', u.phone || '—'));
    tr.appendChild(tdContact);

    const tdAuth = makeEl('td');
    tdAuth.appendChild(
      makeEl(
        'span',
        u.emailVerified ? 'badge badge-ok' : 'badge badge-warn',
        u.emailVerified ? 'Email Verified' : 'Unverified',
      ),
    );
    if (u.hasGoogle) tdAuth.appendChild(makeEl('span', 'badge badge-info', 'Google'));
    if (u.hasPassword) tdAuth.appendChild(makeEl('span', 'badge badge-info', 'Password'));
    tr.appendChild(tdAuth);

    const summary = `${u.accountsCount} acct · ${u.transactionsCount} tx · ${u.budgetsCount} bgt · ${u.goalsCount} goal`;
    tr.appendChild(makeEl('td', 'muted', summary));
    tr.appendChild(makeEl('td', '', u.activeSessionsCount));
    const created = u.createdAt ? new Date(u.createdAt).toLocaleDateString() : '—';
    tr.appendChild(makeEl('td', 'muted', created));

    const tdActions = makeEl('td');
    const wrap = makeEl('div', 'actions');
    const mkBtn = (cls, action, label) => {
      const btn = makeEl('button', cls, label);
      btn.type = 'button';
      btn.dataset.action = action;
      btn.dataset.id = u.id;
      return btn;
    };
    wrap.appendChild(mkBtn('btn btn-secondary btn-sm', 'edit', 'Edit'));
    wrap.appendChild(mkBtn('btn btn-secondary btn-sm', 'revoke', 'Revoke'));
    wrap.appendChild(mkBtn('btn btn-danger btn-sm', 'delete', 'Delete'));
    tdActions.appendChild(wrap);
    tr.appendChild(tdActions);

    tbody.appendChild(tr);
  }
}

function renderPagination() {
  const start = totalUsers === 0 ? 0 : currentOffset + 1;
  const end = Math.min(currentOffset + PAGE_SIZE, totalUsers);
  $('pageInfo').textContent = `Showing ${start}–${end} of ${totalUsers} users`;
  $('prevPageBtn').disabled = currentOffset === 0;
  $('nextPageBtn').disabled = currentOffset + PAGE_SIZE >= totalUsers;
}

async function loadHealth() {
  showAlert($('appError'), '');
  try {
    const [live, ready, metrics, jobs] = await Promise.all([
      api('/health', {}, { auth: false }),
      api('/health/ready', {}, { auth: false }),
      api('/health/metrics', {}, { auth: false }),
      api('/v1/admin/jobs'),
    ]);

    const cards = $('healthCards');
    cards.replaceChildren();
    const items = [
      ['Service', live.status || 'unknown'],
      ['Readiness', `${ready.status || 'unknown'} (${ready.storage || 'n/a'})`],
      ['Cache Mode', metrics.cache ? metrics.cache.mode : 'n/a'],
      ['Circuit Breaker', metrics.cache ? metrics.cache.circuitState : 'n/a'],
      ['Jobs Pending', jobs.pending ?? 0],
      ['Jobs Completed', jobs.completed ?? 0],
      ['Jobs Failed', jobs.failed ?? 0],
    ];
    for (const [label, value] of items) {
      const card = makeEl('div', 'stat-card');
      card.appendChild(makeEl('div', 'stat-label', label));
      card.appendChild(makeEl('div', 'stat-value', value));
      cards.appendChild(card);
    }

    const metricsTbody = $('metricsTbody');
    metricsTbody.replaceChildren();
    const routes = metrics.routes || [];
    if (!routes.length) {
      const tr = makeEl('tr');
      const td = makeEl('td', 'empty-cell', 'No route telemetry recorded yet.');
      td.colSpan = 8;
      tr.appendChild(td);
      metricsTbody.appendChild(tr);
    } else {
      for (const r of routes) {
        const tr = makeEl('tr');
        tr.appendChild(makeEl('td', '', r.route));
        tr.appendChild(makeEl('td', '', r.count));
        tr.appendChild(makeEl('td', '', r.errorCount));
        tr.appendChild(makeEl('td', '', `${(Number(r.errorRate || 0) * 100).toFixed(2)}%`));
        tr.appendChild(makeEl('td', '', r.avgMs));
        tr.appendChild(makeEl('td', '', r.p50Ms));
        tr.appendChild(makeEl('td', '', r.p95Ms));
        tr.appendChild(makeEl('td', '', r.p99Ms));
        metricsTbody.appendChild(tr);
      }
    }

    const jobsTbody = $('jobsTbody');
    jobsTbody.replaceChildren();
    const recent = jobs.recent || [];
    if (!recent.length) {
      const tr = makeEl('tr');
      const td = makeEl('td', 'empty-cell', 'No background jobs have been queued yet.');
      td.colSpan = 5;
      tr.appendChild(td);
      jobsTbody.appendChild(tr);
    } else {
      for (const j of [...recent].reverse()) {
        const tr = makeEl('tr');
        tr.appendChild(makeEl('td', '', j.name));
        const badgeCls =
          j.status === 'completed'
            ? 'badge badge-ok'
            : j.status === 'failed'
              ? 'badge badge-err'
              : 'badge badge-warn';
        const tdStatus = makeEl('td');
        tdStatus.appendChild(makeEl('span', badgeCls, j.status));
        tr.appendChild(tdStatus);
        tr.appendChild(makeEl('td', '', `${j.attempts}/${j.maxRetries}`));
        tr.appendChild(makeEl('td', 'muted', j.updatedAt ? new Date(j.updatedAt).toLocaleString() : '—'));
        tr.appendChild(makeEl('td', 'muted', j.lastError || '—'));
        jobsTbody.appendChild(tr);
      }
    }
  } catch (err) {
    showAlert($('appError'), err.message);
  }
}

function openModal(user) {
  showAlert($('modalError'), '');
  $('editUserId').value = user ? user.id : '';
  $('modalTitle').textContent = user ? 'Edit User' : 'Create User';
  $('fieldDisplayName').value = user ? user.displayName : 'FinTrack User';
  $('fieldEmail').value = user && user.email ? user.email : '';
  $('fieldPhone').value = user && user.phone ? user.phone : '';
  $('fieldPassword').value = '';
  $('fieldEmailVerified').checked = user ? Boolean(user.emailVerified) : true;
  $('fieldPhoneVerified').checked = user ? Boolean(user.phoneVerified) : false;
  $('userModal').classList.remove('hidden');
  $('fieldDisplayName').focus();
}

function closeModal() {
  $('userModal').classList.add('hidden');
}

$('loginForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  showAlert($('loginError'), '');
  const apiBase = $('apiUrlInput').value.trim().replace(/\/$/, '');
  const email = $('loginEmail').value.trim();
  const password = $('loginPassword').value;
  if (!apiBase) {
    showAlert($('loginError'), 'Enter the FinTrack Backend API URL (for example https://api.example.com).');
    return;
  }
  if (!email || !password) {
    showAlert($('loginError'), 'Enter both your admin email and password.');
    return;
  }

  $('loginSubmitBtn').disabled = true;
  try {
    const data = await api(
      '/v1/admin/login',
      { method: 'POST', body: JSON.stringify({ email, password }) },
      { auth: false, base: apiBase },
    );
    setSession(data.accessToken, data.admin.email, apiBase);
    $('loginPassword').value = '';
    showApp();
  } catch (err) {
    showAlert($('loginError'), err.message);
  } finally {
    $('loginSubmitBtn').disabled = false;
  }
});

$('logoutBtn').addEventListener('click', () => {
  clearSession();
  showLogin();
});

$('tabUsersBtn').addEventListener('click', () => setActiveTab('users'));
$('tabHealthBtn').addEventListener('click', () => setActiveTab('health'));
$('refreshUsersBtn').addEventListener('click', loadDashboard);
$('refreshHealthBtn').addEventListener('click', loadHealth);

$('searchInput').addEventListener('input', () => {
  $('clearSearchBtn').classList.toggle('hidden', !$('searchInput').value.trim());
  clearTimeout(searchDebounce);
  searchDebounce = setTimeout(() => {
    currentOffset = 0;
    loadDashboard();
  }, 300);
});

$('clearSearchBtn').addEventListener('click', () => {
  clearTimeout(searchDebounce);
  $('searchInput').value = '';
  $('clearSearchBtn').classList.add('hidden');
  currentOffset = 0;
  loadDashboard();
});

$('searchForm').addEventListener('submit', (e) => {
  e.preventDefault();
  clearTimeout(searchDebounce);
  currentOffset = 0;
  loadDashboard();
});

$('prevPageBtn').addEventListener('click', () => {
  currentOffset = Math.max(0, currentOffset - PAGE_SIZE);
  loadDashboard();
});

$('nextPageBtn').addEventListener('click', () => {
  if (currentOffset + PAGE_SIZE < totalUsers) {
    currentOffset += PAGE_SIZE;
    loadDashboard();
  }
});

$('openCreateBtn').addEventListener('click', () => openModal(null));
$('cancelModalBtn').addEventListener('click', closeModal);

document.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && !$('userModal').classList.contains('hidden')) {
    closeModal();
  }
});

$('userForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  showAlert($('modalError'), '');
  const id = $('editUserId').value;
  const body = {
    displayName: $('fieldDisplayName').value.trim(),
    email: $('fieldEmail').value.trim() || null,
    phone: $('fieldPhone').value.trim() || null,
    emailVerified: $('fieldEmailVerified').checked,
    phoneVerified: $('fieldPhoneVerified').checked,
  };
  const pwd = $('fieldPassword').value;
  if (pwd) body.password = pwd;
  $('saveUserBtn').disabled = true;
  try {
    if (id) {
      await api(`/v1/admin/users/${encodeURIComponent(id)}`, { method: 'PATCH', body: JSON.stringify(body) });
      showAlert($('appNotice'), 'User updated successfully.');
    } else {
      await api('/v1/admin/users', { method: 'POST', body: JSON.stringify(body) });
      showAlert($('appNotice'), 'User created successfully.');
    }
    closeModal();
    await loadDashboard();
  } catch (err) {
    showAlert($('modalError'), err.message);
  } finally {
    $('saveUserBtn').disabled = false;
  }
});

$('usersTbody').addEventListener('click', async (e) => {
  const btn = e.target.closest('button[data-action]');
  if (!btn) return;
  const id = btn.dataset.id;
  const action = btn.dataset.action;
  const user = currentUsers.find((u) => u.id === id);
  if (!user) return;

  if (action === 'edit') {
    openModal(user);
  } else if (action === 'revoke') {
    if (!confirm(`Revoke all active refresh sessions for ${user.email || user.displayName}?`)) return;
    try {
      await api(`/v1/admin/users/${encodeURIComponent(id)}/revoke-sessions`, { method: 'POST' });
      showAlert($('appNotice'), `Revoked sessions for ${user.displayName}.`);
      await loadDashboard();
    } catch (err) {
      showAlert($('appError'), err.message);
    }
  } else if (action === 'delete') {
    if (!confirm(`Permanently delete ${user.email || user.displayName} and all their cloud data and receipts?`)) return;
    try {
      await api(`/v1/admin/users/${encodeURIComponent(id)}`, { method: 'DELETE' });
      showAlert($('appNotice'), `Deleted ${user.displayName} and cascaded all cloud data.`);
      await loadDashboard();
    } catch (err) {
      showAlert($('appError'), err.message);
    }
  }
});

if (getToken()) showApp();
else showLogin();
