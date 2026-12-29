import type { FastifyInstance } from 'fastify';
import { z } from 'zod';
import type { AppEnv } from '../config/env.js';
import { createRequireAdmin, getAdminSigningSecret } from '../middleware/auth.js';
import type { BackgroundJobQueue } from '../services/job-queue.js';
import type { ReceiptStorageService } from '../services/receipt-storage.js';
import type { FinTrackStore } from '../store/data-store.js';
import { toPublicUser } from '../types/models.js';
import {
  constantTimeEqualStrings,
  hashPassword,
  normalizeEmail,
  normalizePhone,
  signAdminToken,
} from '../utils/crypto.js';
import { LoginAttemptGuard } from '../utils/login-guard.js';

export interface AdminRouteDeps {
  env: AppEnv;
  store: FinTrackStore;
  receiptStorage: ReceiptStorageService;
  jobQueue?: BackgroundJobQueue;
}

const ADMIN_HTML = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <link rel="icon" type="image/svg+xml" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='8' fill='%23098253'/%3E%3Cpath d='M9 22V10h13v3H12.5v2.5H20v3h-7.5V22H9z' fill='%23fff'/%3E%3C/svg%3E" />
  <title>FinTrack Admin Panel</title>
  <style>
    :root {
      --bg: #0b1120;
      --panel: #111827;
      --panel-2: #1e293b;
      --border: #334155;
      --text: #f8fafc;
      --muted: #94a3b8;
      --accent: #14b8a6;
      --accent-hover: #0d9488;
      --danger: #ef4444;
      --danger-hover: #dc2626;
      --warn: #f59e0b;
      --ok: #22c55e;
      color-scheme: dark;
    }
    * { box-sizing: border-box; }
    html { scrollbar-gutter: stable; }
    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      font-size: 16px;
      line-height: 1.5;
      background: var(--bg);
      color: var(--text);
      min-height: 100vh;
      overflow-x: hidden;
      accent-color: var(--accent);
      hanging-punctuation: first last;
    }
    blockquote { text-indent: -0.45em; }
    ::selection { background: rgba(20, 184, 166, 0.3); color: var(--text); }
    :focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
    @media (prefers-reduced-motion: reduce) {
      *, *::before, *::after { transition-duration: 0.01ms !important; animation-duration: 0.01ms !important; }
    }
    .hidden { display: none !important; }
    .login-wrap {
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .card {
      background: var(--panel);
      border: 1px solid var(--border);
      border-radius: 14px;
      padding: 28px;
      width: 100%;
      max-width: 420px;
      box-shadow: 0 20px 45px rgba(11, 17, 32, 0.55);
    }
    h1, h2, h3 { margin: 0 0 8px; }
    .sub { color: var(--muted); font-size: 14px; margin-bottom: 20px; }
    label { display: block; font-size: 13px; color: var(--muted); margin: 12px 0 6px; font-weight: 500; }
    input[type="text"], input[type="email"], input[type="password"], input[type="search"] {
      width: 100%;
      padding: 10px 12px;
      border-radius: 8px;
      border: 1px solid var(--border);
      background: var(--panel-2);
      color: var(--text);
      font-size: 14px;
    }
    input:focus { border-color: var(--accent); }
    button {
      cursor: pointer;
      border: 0;
      border-radius: 8px;
      padding: 10px 16px;
      font-size: 14px;
      font-weight: 600;
      white-space: nowrap;
      transition: background-color 0.15s ease, transform 0.1s ease;
    }
    .btn-primary { background: var(--accent); color: #042f2e; }
    .btn-primary:hover { background: var(--accent-hover); color: #ffffff; }
    .btn-secondary { background: var(--panel-2); color: var(--text); border: 1px solid var(--border); }
    .btn-secondary:hover { background: #273549; }
    .btn-danger { background: var(--danger); color: #ffffff; }
    .btn-danger:hover { background: var(--danger-hover); }
    .btn-sm { padding: 6px 10px; font-size: 12px; }
    .error-box {
      margin-top: 12px;
      padding: 10px 12px;
      border-radius: 8px;
      background: rgba(239, 68, 68, 0.15);
      border: 1px solid rgba(239, 68, 68, 0.4);
      color: #fca5a5;
      font-size: 13px;
    }
    .topbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      padding: 16px 24px;
      background: var(--panel);
      border-bottom: 1px solid var(--border);
      gap: 12px;
      flex-wrap: wrap;
    }
    .brand { font-size: 18px; font-weight: 700; color: var(--accent); }
    .brand span { color: var(--muted); font-weight: 400; font-size: 13px; margin-left: 8px; }
    .container { max-width: 1280px; margin: 0 auto; padding: 24px; }
    .stats-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(160px, 1fr));
      gap: 14px;
      margin-bottom: 24px;
    }
    .stat-card {
      background: var(--panel);
      border: 1px solid var(--border);
      border-radius: 12px;
      padding: 16px;
    }
    .stat-label { font-size: 12px; color: var(--muted); text-transform: uppercase; letter-spacing: 0.04em; font-weight: 500; }
    .stat-value { font-size: 24px; font-weight: 700; margin-top: 6px; font-variant-numeric: tabular-nums slashed-zero; }
    .toolbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      margin-bottom: 16px;
      flex-wrap: wrap;
    }
    .search-box { display: flex; gap: 8px; flex: 1; max-width: 440px; }
    .table-wrap {
      background: var(--panel);
      border: 1px solid var(--border);
      border-radius: 12px;
      overflow-x: auto;
    }
    table { width: 100%; border-collapse: collapse; font-size: 13px; font-variant-numeric: tabular-nums slashed-zero; }
    th, td { padding: 12px 14px; text-align: left; border-bottom: 1px solid var(--border); vertical-align: middle; }
    th { color: var(--muted); font-weight: 600; background: rgba(30, 41, 59, 0.5); white-space: nowrap; }
    tr:last-child td { border-bottom: 0; }
    .badge {
      display: inline-block;
      padding: 2px 8px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 600;
      margin-right: 4px;
    }
    .badge-ok { background: rgba(34, 197, 94, 0.16); color: #86efac; }
    .badge-warn { background: rgba(245, 158, 11, 0.16); color: #fcd34d; }
    .badge-info { background: rgba(20, 184, 166, 0.16); color: #5eead4; }
    .actions { display: flex; gap: 6px; flex-wrap: wrap; }
    .pagination {
      display: flex;
      align-items: center;
      justify-content: space-between;
      margin-top: 14px;
      color: var(--muted);
      font-size: 13px;
    }
    .modal-backdrop {
      position: fixed;
      inset: 0;
      background: rgba(2, 6, 23, 0.75);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
      z-index: 50;
    }
    .modal {
      background: var(--panel);
      border: 1px solid var(--border);
      border-radius: 14px;
      padding: 24px;
      width: 100%;
      max-width: 480px;
    }
    .modal-footer { display: flex; justify-content: flex-end; gap: 10px; margin-top: 20px; }
    .checkbox-row { display: flex; align-items: center; gap: 8px; margin-top: 12px; font-size: 13px; }
    .muted { color: var(--muted); font-size: 12px; }
  </style>
</head>
<body>
  <div id="loginView" class="login-wrap">
    <form id="loginForm" class="card">
      <h1>FinTrack Admin</h1>
      <p class="sub">Sign in with your administrator credentials to manage users.</p>
      <label for="loginEmail">Admin Email</label>
      <input id="loginEmail" type="email" required autocomplete="username" placeholder="admin@example.com" />
      <label for="loginPassword">Password</label>
      <input id="loginPassword" type="password" required autocomplete="current-password" />
      <div id="loginError" class="error-box hidden"></div>
      <div style="margin-top: 20px;">
        <button type="submit" class="btn-primary" style="width: 100%;">Sign In</button>
      </div>
    </form>
  </div>

  <div id="appView" class="hidden">
    <div class="topbar">
      <div class="brand">FinTrack Admin <span>User Management Console</span></div>
      <div style="display:flex;align-items:center;gap:12px;">
        <span id="adminIdentity" class="muted"></span>
        <button id="logoutBtn" class="btn-secondary btn-sm">Sign Out</button>
      </div>
    </div>

    <div class="container">
      <div id="statsGrid" class="stats-grid"></div>

      <div class="toolbar">
        <form id="searchForm" class="search-box">
          <input id="searchInput" type="search" placeholder="Search by email, phone, name, or ID..." />
          <button type="submit" class="btn-secondary">Search</button>
        </form>
        <div style="display:flex;gap:8px;">
          <button id="refreshBtn" class="btn-secondary">Refresh</button>
          <button id="openCreateBtn" class="btn-primary">+ New User</button>
        </div>
      </div>

      <div id="appError" class="error-box hidden" style="margin-bottom: 14px;"></div>

      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <th>User</th>
              <th>Contact</th>
              <th>Auth & Verification</th>
              <th>Cloud Data</th>
              <th>Sessions</th>
              <th>Created</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody id="usersTbody"></tbody>
        </table>
      </div>

      <div class="pagination">
        <span id="pageInfo"></span>
        <div style="display:flex;gap:8px;">
          <button id="prevPageBtn" class="btn-secondary btn-sm">Previous</button>
          <button id="nextPageBtn" class="btn-secondary btn-sm">Next</button>
        </div>
      </div>
    </div>
  </div>

  <div id="userModal" class="modal-backdrop hidden">
    <form id="userForm" class="modal">
      <h2 id="modalTitle">Edit User</h2>
      <input type="hidden" id="editUserId" />
      <label for="fieldDisplayName">Display Name</label>
      <input id="fieldDisplayName" type="text" required maxlength="80" />
      <label for="fieldEmail">Email</label>
      <input id="fieldEmail" type="email" placeholder="user@example.com" />
      <label for="fieldPhone">Phone (E.164, e.g. +919876543210)</label>
      <input id="fieldPhone" type="text" placeholder="+919876543210" />
      <label for="fieldPassword">Password <span class="muted">(leave blank to keep existing)</span></label>
      <input id="fieldPassword" type="password" minlength="8" maxlength="128" placeholder="Min 8 characters" />
      <div class="checkbox-row">
        <input id="fieldEmailVerified" type="checkbox" />
        <label for="fieldEmailVerified" style="margin:0;">Email Verified</label>
      </div>
      <div class="checkbox-row">
        <input id="fieldPhoneVerified" type="checkbox" />
        <label for="fieldPhoneVerified" style="margin:0;">Phone Verified</label>
      </div>
      <div id="modalError" class="error-box hidden"></div>
      <div class="modal-footer">
        <button type="button" id="cancelModalBtn" class="btn-secondary">Cancel</button>
        <button type="submit" class="btn-primary">Save</button>
      </div>
    </form>
  </div>

  <script>
    (function () {
      const TOKEN_KEY = 'fintrack_admin_token';
      const EMAIL_KEY = 'fintrack_admin_email';
      const PAGE_SIZE = 25;
      let currentOffset = 0;
      let totalUsers = 0;
      let currentUsers = [];

      const $ = (id) => document.getElementById(id);

      function escapeHtml(value) {
        return String(value ?? '')
          .replace(/&/g, '&amp;')
          .replace(/</g, '&lt;')
          .replace(/>/g, '&gt;')
          .replace(/"/g, '&quot;')
          .replace(/'/g, '&#39;');
      }

      function getToken() { return sessionStorage.getItem(TOKEN_KEY) || ''; }
      function setSession(token, email) {
        sessionStorage.setItem(TOKEN_KEY, token);
        sessionStorage.setItem(EMAIL_KEY, email);
      }
      function clearSession() {
        sessionStorage.removeItem(TOKEN_KEY);
        sessionStorage.removeItem(EMAIL_KEY);
      }

      async function api(path, options = {}) {
        const headers = Object.assign({ 'Content-Type': 'application/json' }, options.headers || {});
        const token = getToken();
        if (token) headers['Authorization'] = 'Bearer ' + token;
        const res = await fetch(path, Object.assign({}, options, { headers }));
        const data = await res.json().catch(() => ({}));
        if (res.status === 401) {
          clearSession();
          showLogin();
          throw new Error(data.message || 'Session expired. Please sign in again.');
        }
        if (!res.ok) throw new Error(data.message || 'Request failed (' + res.status + ')');
        return data;
      }

      function showLogin() {
        $('loginView').classList.remove('hidden');
        $('appView').classList.add('hidden');
      }

      function showApp() {
        $('loginView').classList.add('hidden');
        $('appView').classList.remove('hidden');
        $('adminIdentity').textContent = sessionStorage.getItem(EMAIL_KEY) || '';
        loadDashboard();
      }

      function showError(el, msg) {
        if (!msg) {
          el.classList.add('hidden');
          el.textContent = '';
          return;
        }
        el.textContent = msg;
        el.classList.remove('hidden');
      }

      async function loadDashboard() {
        showError($('appError'), '');
        try {
          const search = encodeURIComponent($('searchInput').value.trim());
          const [stats, list] = await Promise.all([
            api('/v1/admin/stats'),
            api('/v1/admin/users?search=' + search + '&limit=' + PAGE_SIZE + '&offset=' + currentOffset),
          ]);
          renderStats(stats);
          currentUsers = list.users || [];
          totalUsers = list.total || 0;
          renderUsers(currentUsers);
          renderPagination();
        } catch (err) {
          showError($('appError'), err.message);
        }
      }

      function makeEl(tag, className, text) {
        const node = document.createElement(tag);
        if (className) node.className = className;
        if (text !== undefined && text !== null) node.textContent = String(text);
        return node;
      }

      function renderStats(s) {
        const items = [
          ['Total Users', s.totalUsers],
          ['Verified Emails', s.verifiedEmails],
          ['Google Sign-In', s.googleUsers],
          ['Accounts', s.totalAccounts],
          ['Transactions', s.totalTransactions],
          ['Budgets', s.totalBudgets],
          ['Goals', s.totalGoals],
        ];
        const grid = $('statsGrid');
        grid.replaceChildren();
        items.forEach(([label, val]) => {
          const card = makeEl('div', 'stat-card');
          card.appendChild(makeEl('div', 'stat-label', label));
          card.appendChild(makeEl('div', 'stat-value', val));
          grid.appendChild(card);
        });
      }

      function renderUsers(users) {
        const tbody = $('usersTbody');
        tbody.replaceChildren();
        if (!users.length) {
          const tr = makeEl('tr');
          const td = makeEl('td', 'muted', 'No users found.');
          td.colSpan = 7;
          td.style.textAlign = 'center';
          td.style.padding = '24px';
          tr.appendChild(td);
          tbody.appendChild(tr);
          return;
        }
        users.forEach((u) => {
          const tr = makeEl('tr');

          const tdUser = makeEl('td');
          tdUser.appendChild(makeEl('strong', '', u.displayName));
          tdUser.appendChild(makeEl('div', 'muted', u.id));
          tr.appendChild(tdUser);

          const tdContact = makeEl('td');
          tdContact.appendChild(makeEl('div', '', u.email || '-'));
          tdContact.appendChild(makeEl('div', 'muted', u.phone || '-'));
          tr.appendChild(tdContact);

          const tdAuth = makeEl('td');
          tdAuth.appendChild(
            makeEl('span', u.emailVerified ? 'badge badge-ok' : 'badge badge-warn', u.emailVerified ? 'Email Verified' : 'Email Unverified')
          );
          if (u.hasGoogle) tdAuth.appendChild(makeEl('span', 'badge badge-info', 'Google'));
          if (u.hasPassword) tdAuth.appendChild(makeEl('span', 'badge badge-info', 'Password'));
          tr.appendChild(tdAuth);

          const dataSummary = u.accountsCount + ' acct · ' + u.transactionsCount + ' tx · ' + u.budgetsCount + ' bgt · ' + u.goalsCount + ' goal';
          tr.appendChild(makeEl('td', 'muted', dataSummary));
          tr.appendChild(makeEl('td', '', u.activeSessionsCount));
          const created = u.createdAt ? new Date(u.createdAt).toLocaleDateString() : '-';
          tr.appendChild(makeEl('td', 'muted', created));

          const tdActions = makeEl('td');
          const actionsWrap = makeEl('div', 'actions');
          const mkBtn = (cls, action, label) => {
            const b = makeEl('button', cls, label);
            b.type = 'button';
            b.setAttribute('data-action', action);
            b.setAttribute('data-id', u.id);
            return b;
          };
          actionsWrap.appendChild(mkBtn('btn-secondary btn-sm', 'edit', 'Edit'));
          actionsWrap.appendChild(mkBtn('btn-secondary btn-sm', 'revoke', 'Revoke'));
          actionsWrap.appendChild(mkBtn('btn-danger btn-sm', 'delete', 'Delete'));
          tdActions.appendChild(actionsWrap);
          tr.appendChild(tdActions);

          tbody.appendChild(tr);
        });
      }

      function renderPagination() {
        const start = totalUsers === 0 ? 0 : currentOffset + 1;
        const end = Math.min(currentOffset + PAGE_SIZE, totalUsers);
        $('pageInfo').textContent = 'Showing ' + start + '–' + end + ' of ' + totalUsers + ' users';
        $('prevPageBtn').disabled = currentOffset === 0;
        $('nextPageBtn').disabled = currentOffset + PAGE_SIZE >= totalUsers;
      }

      function openModal(user) {
        showError($('modalError'), '');
        $('editUserId').value = user ? user.id : '';
        $('modalTitle').textContent = user ? 'Edit User' : 'Create User';
        $('fieldDisplayName').value = user ? user.displayName : 'FinTrack User';
        $('fieldEmail').value = user && user.email ? user.email : '';
        $('fieldPhone').value = user && user.phone ? user.phone : '';
        $('fieldPassword').value = '';
        $('fieldEmailVerified').checked = user ? Boolean(user.emailVerified) : true;
        $('fieldPhoneVerified').checked = user ? Boolean(user.phoneVerified) : false;
        $('userModal').classList.remove('hidden');
      }

      function closeModal() { $('userModal').classList.add('hidden'); }

      $('loginForm').addEventListener('submit', async (e) => {
        e.preventDefault();
        showError($('loginError'), '');
        try {
          const data = await api('/v1/admin/login', {
            method: 'POST',
            body: JSON.stringify({
              email: $('loginEmail').value.trim(),
              password: $('loginPassword').value,
            }),
          });
          setSession(data.accessToken, data.admin.email);
          $('loginPassword').value = '';
          showApp();
        } catch (err) {
          showError($('loginError'), err.message);
        }
      });

      $('logoutBtn').addEventListener('click', () => { clearSession(); showLogin(); });
      $('refreshBtn').addEventListener('click', loadDashboard);
      $('searchForm').addEventListener('submit', (e) => { e.preventDefault(); currentOffset = 0; loadDashboard(); });
      $('prevPageBtn').addEventListener('click', () => { currentOffset = Math.max(0, currentOffset - PAGE_SIZE); loadDashboard(); });
      $('nextPageBtn').addEventListener('click', () => { if (currentOffset + PAGE_SIZE < totalUsers) { currentOffset += PAGE_SIZE; loadDashboard(); } });
      $('openCreateBtn').addEventListener('click', () => openModal(null));
      $('cancelModalBtn').addEventListener('click', closeModal);

      $('userForm').addEventListener('submit', async (e) => {
        e.preventDefault();
        showError($('modalError'), '');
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
        try {
          if (id) {
            await api('/v1/admin/users/' + encodeURIComponent(id), { method: 'PATCH', body: JSON.stringify(body) });
          } else {
            await api('/v1/admin/users', { method: 'POST', body: JSON.stringify(body) });
          }
          closeModal();
          await loadDashboard();
        } catch (err) {
          showError($('modalError'), err.message);
        }
      });

      $('usersTbody').addEventListener('click', async (e) => {
        const btn = e.target.closest('button[data-action]');
        if (!btn) return;
        const id = btn.getAttribute('data-id');
        const action = btn.getAttribute('data-action');
        const user = currentUsers.find((u) => u.id === id);
        if (!user) return;

        if (action === 'edit') {
          openModal(user);
        } else if (action === 'revoke') {
          if (!confirm('Revoke all active refresh sessions for ' + (user.email || user.displayName) + '?')) return;
          try {
            await api('/v1/admin/users/' + encodeURIComponent(id) + '/revoke-sessions', { method: 'POST' });
            await loadDashboard();
          } catch (err) {
            showError($('appError'), err.message);
          }
        } else if (action === 'delete') {
          if (!confirm('Permanently delete ' + (user.email || user.displayName) + ' and all their cloud data?')) return;
          try {
            await api('/v1/admin/users/' + encodeURIComponent(id), { method: 'DELETE' });
            await loadDashboard();
          } catch (err) {
            showError($('appError'), err.message);
          }
        }
      });

      if (getToken()) showApp(); else showLogin();
    })();
  </script>
</body>
</html>`;

export async function registerAdminRoutes(
  app: FastifyInstance,
  deps: AdminRouteDeps,
): Promise<void> {
  const { env, store, receiptStorage, jobQueue } = deps;
  const requireAdmin = createRequireAdmin(env);
  const adminSecret = getAdminSigningSecret(env);
  const adminLoginGuard = new LoginAttemptGuard(5, 5 * 60 * 1000);

  app.get('/admin', async (_request, reply) => {
    reply.header(
      'Content-Security-Policy',
      "default-src 'self'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'self' data: https:; connect-src 'self'; frame-ancestors 'none';",
    );
    reply.header('X-Frame-Options', 'DENY');
    reply.type('text/html; charset=utf-8');
    return reply.send(ADMIN_HTML);
  });

  app.post(
    '/v1/admin/login',
    { config: { rateLimit: { max: 5, timeWindow: '1 minute' } } },
    async (request, reply) => {
      if (!env.ADMIN_EMAIL || !env.ADMIN_PASSWORD) {
        return reply.code(503).send({
          error: 'ADMIN_NOT_CONFIGURED',
          message: 'Admin panel credentials are not configured on the server.',
        });
      }

      const schema = z.object({
        email: z.string().email(),
        password: z.string().min(1).max(128),
      });
      const parsed = schema.safeParse(request.body);
      if (!parsed.success) {
        return reply.code(400).send({ error: 'VALIDATION_ERROR', message: 'Email and password are required.' });
      }

      const guardKey = `${request.ip}:admin:${normalizeEmail(parsed.data.email)}`;
      const lockState = adminLoginGuard.checkBlocked(guardKey);
      if (lockState.blocked) {
        reply.header('Retry-After', String(lockState.retryAfterSeconds));
        return reply.code(429).send({
          error: 'ADMIN_LOCKED',
          retryAfterSeconds: lockState.retryAfterSeconds,
          message: `Too many failed admin login attempts. Try again in ${lockState.retryAfterSeconds} seconds.`,
        });
      }

      const emailOk = constantTimeEqualStrings(
        normalizeEmail(parsed.data.email),
        normalizeEmail(env.ADMIN_EMAIL),
      );
      const passOk = constantTimeEqualStrings(parsed.data.password, env.ADMIN_PASSWORD);

      if (!emailOk || !passOk) {
        adminLoginGuard.recordFailure(guardKey);
        return reply.code(401).send({ error: 'INVALID_CREDENTIALS', message: 'Invalid admin credentials.' });
      }

      adminLoginGuard.clear(guardKey);
      const ttlSeconds = 3600;
      const accessToken = signAdminToken(normalizeEmail(env.ADMIN_EMAIL), adminSecret, ttlSeconds);
      return reply.send({
        accessToken,
        expiresIn: ttlSeconds,
        admin: { email: normalizeEmail(env.ADMIN_EMAIL) },
      });
    },
  );

  app.get('/v1/admin/stats', { preHandler: requireAdmin }, async (_request, reply) => {
    const stats = await store.getAdminStats();
    return reply.send(stats);
  });

  app.get('/v1/admin/jobs', { preHandler: requireAdmin }, async (_request, reply) => {
    return reply.send(
      jobQueue
        ? jobQueue.summary()
        : { pending: 0, running: 0, completed: 0, failed: 0, recent: [] },
    );
  });

  app.get('/v1/admin/users', { preHandler: requireAdmin }, async (request, reply) => {
    const query = request.query as { search?: string; limit?: string; offset?: string };
    const limit = query.limit ? Number(query.limit) : 50;
    const offset = query.offset ? Number(query.offset) : 0;
    const result = await store.listUsersForAdmin({
      search: query.search,
      limit: Number.isFinite(limit) ? limit : 50,
      offset: Number.isFinite(offset) ? offset : 0,
    });
    return reply.send(result);
  });

  app.post('/v1/admin/users', { preHandler: requireAdmin }, async (request, reply) => {
    const schema = z
      .object({
        displayName: z.string().trim().min(1).max(80).default('FinTrack User'),
        email: z.string().email().nullable().optional(),
        phone: z.string().min(8).nullable().optional(),
        password: z.string().min(8).max(128).optional(),
        emailVerified: z.boolean().default(true),
        phoneVerified: z.boolean().default(false),
      })
      .refine((v) => Boolean(v.email || v.phone), {
        message: 'Provide at least an email or phone number.',
      });

    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        message: parsed.error.issues[0]?.message ?? 'Invalid user payload.',
      });
    }

    const email = parsed.data.email ? normalizeEmail(parsed.data.email) : null;
    let phone: string | null = null;
    if (parsed.data.phone) {
      try {
        phone = normalizePhone(parsed.data.phone);
      } catch (err) {
        return reply.code(400).send({
          error: 'INVALID_PHONE',
          message: err instanceof Error ? err.message : 'Invalid phone number.',
        });
      }
    }

    if (email && (await store.findUserByEmail(email))) {
      return reply.code(409).send({ error: 'EMAIL_EXISTS', message: 'Email is already registered.' });
    }
    if (phone && (await store.findUserByPhone(phone))) {
      return reply.code(409).send({ error: 'PHONE_EXISTS', message: 'Phone number is already registered.' });
    }

    const user = await store.createUser({
      displayName: parsed.data.displayName,
      email,
      phone,
      passwordHash: parsed.data.password ? await hashPassword(parsed.data.password) : null,
      emailVerified: parsed.data.emailVerified,
      phoneVerified: parsed.data.phoneVerified,
    });

    return reply.code(201).send({ user: toPublicUser(user) });
  });

  app.patch('/v1/admin/users/:id', { preHandler: requireAdmin }, async (request, reply) => {
    const { id } = request.params as { id: string };
    const existing = await store.findUserById(id);
    if (!existing) {
      return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'User not found.' });
    }

    const schema = z.object({
      displayName: z.string().trim().min(1).max(80).optional(),
      email: z.string().email().nullable().optional(),
      phone: z.string().min(8).nullable().optional(),
      password: z.string().min(8).max(128).optional(),
      emailVerified: z.boolean().optional(),
      phoneVerified: z.boolean().optional(),
    });
    const parsed = schema.safeParse(request.body);
    if (!parsed.success) {
      return reply.code(400).send({
        error: 'VALIDATION_ERROR',
        message: parsed.error.issues[0]?.message ?? 'Invalid update payload.',
      });
    }

    let emailPatch: string | null | undefined = undefined;
    if (parsed.data.email !== undefined) {
      emailPatch = parsed.data.email ? normalizeEmail(parsed.data.email) : null;
      if (emailPatch) {
        const conflict = await store.findUserByEmail(emailPatch);
        if (conflict && conflict.id !== id) {
          return reply.code(409).send({ error: 'EMAIL_EXISTS', message: 'Email is already in use.' });
        }
      }
    }

    let phonePatch: string | null | undefined = undefined;
    if (parsed.data.phone !== undefined) {
      if (parsed.data.phone) {
        try {
          phonePatch = normalizePhone(parsed.data.phone);
        } catch (err) {
          return reply.code(400).send({
            error: 'INVALID_PHONE',
            message: err instanceof Error ? err.message : 'Invalid phone number.',
          });
        }
        const conflict = await store.findUserByPhone(phonePatch);
        if (conflict && conflict.id !== id) {
          return reply.code(409).send({ error: 'PHONE_EXISTS', message: 'Phone is already in use.' });
        }
      } else {
        phonePatch = null;
      }
    }

    const passwordHash = parsed.data.password
      ? await hashPassword(parsed.data.password)
      : undefined;

    const updated = await store.updateUser(id, {
      ...(parsed.data.displayName !== undefined ? { displayName: parsed.data.displayName } : {}),
      ...(emailPatch !== undefined ? { email: emailPatch } : {}),
      ...(phonePatch !== undefined ? { phone: phonePatch } : {}),
      ...(passwordHash !== undefined ? { passwordHash } : {}),
      ...(parsed.data.emailVerified !== undefined ? { emailVerified: parsed.data.emailVerified } : {}),
      ...(parsed.data.phoneVerified !== undefined ? { phoneVerified: parsed.data.phoneVerified } : {}),
    });

    if (passwordHash) {
      await store.revokeAllUserRefreshTokens(id);
    }

    return reply.send({ user: updated ? toPublicUser(updated) : null });
  });

  app.post(
    '/v1/admin/users/:id/revoke-sessions',
    { preHandler: requireAdmin },
    async (request, reply) => {
      const { id } = request.params as { id: string };
      const existing = await store.findUserById(id);
      if (!existing) {
        return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'User not found.' });
      }
      await store.revokeAllUserRefreshTokens(id);
      return reply.send({ ok: true });
    },
  );

  app.delete('/v1/admin/users/:id', { preHandler: requireAdmin }, async (request, reply) => {
    const { id } = request.params as { id: string };
    const existing = await store.findUserById(id);
    if (!existing) {
      return reply.code(404).send({ error: 'USER_NOT_FOUND', message: 'User not found.' });
    }
    await receiptStorage.deleteAllForUser(id);
    await store.deleteUserCascade(id);
    return reply.send({ ok: true });
  });
}
