import { getEnvironmentConfig } from './config.js';
import {
  FACULTY_DATA,
  COURSES_DATA,
  LABS_DATA,
  RESEARCH_DATA,
  EVENTS_DATA,
} from './data.js';

function applyEnvironmentIndicators() {
  const cfg = getEnvironmentConfig();
  const envBar = document.getElementById('env-bar');
  const envBadge = document.getElementById('env-badge');
  const envMessage = document.getElementById('env-message');

  if (envBar) {
    envBar.classList.remove('env-bar--staging', 'env-bar--production');
    envBar.classList.add(cfg.isProduction ? 'env-bar--production' : 'env-bar--staging');
  }
  if (envBadge) envBadge.textContent = cfg.envName;
  if (envMessage) envMessage.textContent = cfg.bannerMessage;

  const setText = (id, value) => {
    const el = document.getElementById(id);
    if (el) el.textContent = value;
  };

  setText('meta-version', cfg.buildVersion);
  setText('meta-commit', cfg.commitSha);
  setText('meta-target', cfg.deployTarget);
  setText('footer-env', cfg.envName);
  setText('footer-version', cfg.buildVersion);
  setText('footer-commit', cfg.commitSha);
  setText('footer-time', cfg.buildTimestamp);
  setText('current-year', String(new Date().getFullYear()));
}

function renderFaculty(filter = 'all') {
  const grid = document.getElementById('faculty-grid');
  if (!grid) return;

  const items =
    filter === 'all'
      ? FACULTY_DATA
      : FACULTY_DATA.filter((item) => item.specialization === filter);

  grid.innerHTML = items
    .map(
      (f) => `
      <article class="card">
        <div class="faculty-card__header">
          <span class="avatar" aria-hidden="true">${f.initials}</span>
          <div>
            <h3>${f.name}</h3>
            <div class="faculty-card__role">${f.role}</div>
          </div>
        </div>
        <div class="card__meta">
          <span class="tag">${f.specialization}</span>
        </div>
        <p>${f.bio}</p>
        <p style="margin-top:0.6rem;font-size:0.84rem;"><strong>Office:</strong> ${f.office}</p>
      </article>
    `
    )
    .join('');
}

function renderCourses(filter = 'all') {
  const grid = document.getElementById('courses-grid');
  if (!grid) return;

  const items =
    filter === 'all' ? COURSES_DATA : COURSES_DATA.filter((item) => item.track === filter);

  grid.innerHTML = items
    .map(
      (c) => `
      <article class="card">
        <div class="card__meta">
          <span class="tag">${c.code}</span>
          <span class="tag">${c.semester}</span>
          <span class="tag">${c.credits} Credits</span>
        </div>
        <h3>${c.title}</h3>
        <p>${c.summary}</p>
      </article>
    `
    )
    .join('');
}

function renderLabs() {
  const grid = document.getElementById('labs-grid');
  if (!grid) return;

  grid.innerHTML = LABS_DATA.map(
    (lab) => `
      <article class="card">
        <div class="card__meta">
          <span class="tag">${lab.room}</span>
          <span class="tag">${lab.capacity}</span>
        </div>
        <h3>${lab.name}</h3>
        <p>${lab.focus}</p>
      </article>
    `
  ).join('');
}

function renderResearch() {
  const grid = document.getElementById('research-grid');
  if (!grid) return;

  grid.innerHTML = RESEARCH_DATA.map(
    (r) => `
      <article class="card">
        <h3>${r.area}</h3>
        <p style="margin-bottom:0.6rem;font-size:0.85rem;"><strong>Lead:</strong> ${r.lead}</p>
        <p>${r.summary}</p>
      </article>
    `
  ).join('');
}

function renderEvents() {
  const list = document.getElementById('events-list');
  if (!list) return;

  list.innerHTML = EVENTS_DATA.map(
    (ev) => `
      <article class="event-item">
        <div class="event-date" aria-label="${ev.month} ${ev.day}">
          <span class="event-date__day">${ev.day}</span>
          <span class="event-date__month">${ev.month}</span>
        </div>
        <div>
          <span class="tag" style="margin-bottom:0.4rem;">${ev.category}</span>
          <h3 style="margin:0 0 0.25rem;color:var(--color-navy);font-size:1.08rem;">${ev.title}</h3>
          <p style="margin:0;color:var(--color-text-muted);font-size:0.92rem;">${ev.details}</p>
        </div>
      </article>
    `
  ).join('');
}

function setupFilters() {
  document.querySelectorAll('[data-faculty-filter]').forEach((btn) => {
    btn.addEventListener('click', () => {
      document
        .querySelectorAll('[data-faculty-filter]')
        .forEach((b) => b.classList.remove('is-active'));
      btn.classList.add('is-active');
      renderFaculty(btn.getAttribute('data-faculty-filter') || 'all');
    });
  });

  document.querySelectorAll('[data-course-filter]').forEach((btn) => {
    btn.addEventListener('click', () => {
      document
        .querySelectorAll('[data-course-filter]')
        .forEach((b) => b.classList.remove('is-active'));
      btn.classList.add('is-active');
      renderCourses(btn.getAttribute('data-course-filter') || 'all');
    });
  });
}

function setupNavigation() {
  const toggle = document.getElementById('nav-toggle');
  const nav = document.getElementById('primary-nav');
  if (!toggle || !nav) return;

  toggle.addEventListener('click', () => {
    const isOpen = nav.classList.toggle('is-open');
    toggle.setAttribute('aria-expanded', String(isOpen));
  });

  nav.querySelectorAll('a').forEach((link) => {
    link.addEventListener('click', () => {
      nav.classList.remove('is-open');
      toggle.setAttribute('aria-expanded', 'false');
    });
  });
}

function setupContactForm() {
  const form = document.getElementById('contact-form');
  const status = document.getElementById('form-status');
  if (!form || !status) return;

  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const name = form.querySelector('#contact-name')?.value.trim();
    const email = form.querySelector('#contact-email')?.value.trim();
    const message = form.querySelector('#contact-message')?.value.trim();

    if (!name || !email || !email.includes('@') || !message) {
      status.textContent = 'Please complete your name, a valid email address, and your message.';
      status.className = 'form-status form-status--error';
      return;
    }

    status.textContent = `Thank you, ${name}. Your inquiry has been recorded for the IT Department office.`;
    status.className = 'form-status form-status--success';
    form.reset();
  });
}

document.addEventListener('DOMContentLoaded', () => {
  applyEnvironmentIndicators();
  renderFaculty();
  renderCourses();
  renderLabs();
  renderResearch();
  renderEvents();
  setupFilters();
  setupNavigation();
  setupContactForm();
});
