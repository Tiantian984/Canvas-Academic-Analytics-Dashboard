const API = {
  summary: '/summary',
  terms: '/terms',
};

const $ = (s) => document.querySelector(s);
async function j(p) { const r = await fetch(p); if (!r.ok) throw new Error(`GET ${p} ${r.status}`); return r.json(); }
const now = () => new Date();
const daysFromNow = (d) => new Date(now().getTime() + d * 24 * 60 * 60 * 1000);

function parseISO(s) { try { return s ? new Date(s) : null; } catch (_) { return null; } }
function fmtDate(d) { if (!d) return '—'; return new Date(d).toLocaleString(); }
function within7Days(due) {
  if (!due) return false;
  const d = parseISO(due);
  const in7 = daysFromNow(7);
  return d >= now() && d <= in7;
}
function isOverdue(a) {
  const due = parseISO(a.due_at);
  const submitted = parseISO(a?.submission?.submitted_at);
  const missing = a?.submission?.missing === true;
  if (!due) return false;
  const pastDue = due < now();
  const notSubmitted = !submitted;
  return (missing || (pastDue && notSubmitted));
}
function isGraded(a) {
  const st = a?.submission?.workflow_state;
  return st === 'graded';
}
function isOpen(a) {
  return !isGraded(a) && !isOverdue(a) && !within7Days(a.due_at);
}

function statusPill(a) {
  if (isGraded(a))  return '<span class="pill pill-graded">Graded</span>';
  if (isOverdue(a)) return '<span class="pill pill-overdue">Overdue</span>';
  if (within7Days(a.due_at)) return '<span class="pill pill-upcoming">Upcoming</span>';
  return '<span class="pill pill-open">Open</span>';
}

/* Kpi */
async function loadSummary() {
  const s = await j(API.summary);
  $('#kpi-total').textContent = s.summary?.total_assignments ?? '—';
  $('#kpi-due7').textContent = s.summary?.due_7d ?? '—';
  $('#kpi-overdue').textContent = s.summary?.overdue ?? '—';
  $('#kpi-graded-rate').textContent = (s.summary?.graded_rate ?? null) != null ? `${s.summary.graded_rate.toFixed(1)}%` : '—';
  $('#kpi-avg-score').textContent = (s.summary?.avg_assignment_score ?? null) != null ? s.summary.avg_assignment_score.toFixed(1) : '—';
}

/* Terms */
let TERMS = []; 

async function loadTerms() {
  TERMS = await j(API.terms);

  // term filter
  const tf = $('#term-filter');
  TERMS.forEach(t => {
    const opt = document.createElement('option');
    opt.value = t.term_name;
    opt.textContent = t.term_name;
    tf.appendChild(opt);
  });

  // render UI
  renderTerms(TERMS);

  // chart
  renderTermChart(TERMS);
}

function renderTermChart(terms) {
  const ctx = document.getElementById('termChart');
  if (!ctx || !window.Chart) return;
  const labels = terms.map(t => t.term_name);
  const totals = terms.map(t => t.term_counts?.total ?? 0);

  new Chart(ctx, {
    type: 'bar',
    data: { labels, datasets: [{ label: 'Assignments', data: totals }] },
    options: { responsive: true, scales: { y: { beginAtZero: true } } }
  });
}

function assignmentRow(a, courseName) {
  const due = parseISO(a.due_at);
  const pts = (a.points_possible ?? '—');
  const score = (a?.submission?.score ?? '—');

  return `
    <tr>
      <td>
        <div class="item-name"><a href="#">${a.name}</a></div>
        <div class="course-meta">Course: ${courseName}</div>
      </td>
      <td>${fmtDate(due)}</td>
      <td>${pts}</td>
      <td>${statusPill(a)}</td>
      <td>${score}</td>
    </tr>
  `;
}

function termBlock(t) {
  // Upcoming list
  const upcoming = (t.upcoming ?? []).map(u => `
    <li class="upcoming-item">
      <div><strong>${u.name}</strong> — <span class="course-meta">${u.course_name}</span></div>
      <div>Due: ${fmtDate(u.due_at)} · Pts: ${u.points_possible ?? '—'} · ${statusPill(u)}</div>
    </li>
  `).join('');

  // All assignments table
  const rows = (t.courses ?? []).flatMap(c => (c.assignments ?? []).map(a => assignmentRow(a, c.course_name))).join('');

  return `
    <details class="term" open>
      <summary class="term-header">
        <span class="term-name">${t.term_name}</span>
        <span class="term-metrics">
          Total: <strong>${t.term_counts?.total ?? 0}</strong> ·
          Due ≤7d: <strong>${t.term_counts?.due_7d ?? 0}</strong> ·
          Overdue: <strong>${t.term_counts?.overdue ?? 0}</strong> ·
          Graded: <strong>${t.term_counts?.graded ?? 0}</strong>
        </span>
      </summary>

      <div class="term-body">
        <!-- Upcoming -->
        <h3>Upcoming (next 7 days)</h3>
        ${upcoming ? `<ul class="upcoming-list">${upcoming}</ul>` : `<p class="subtitle">No upcoming items in the next 7 days.</p>`}

        <!-- Assignments table -->
        <h3 style="margin-top:12px;">All Assignments</h3>
        <table class="assignments" aria-label="Assignments in ${t.term_name}">
          <thead>
            <tr>
              <th>Assignment</th>
              <th>Due</th>
              <th>Points</th>
              <th>Status</th>
              <th>Score</th>
            </tr>
          </thead>
          <tbody>${rows}</tbody>
        </table>
      </div>
    </details>
  `;
}

function renderTerms(terms) {
  $('#terms').innerHTML = terms.map(termBlock).join('');
}

/* Filters */
function applyFilters() {
  const termVal = $('#term-filter').value;
  const statusVal = $('#status-filter').value; // all | upcoming | overdue | graded | open
  const q = $('#search').value.trim().toLowerCase();

  document.querySelectorAll('.term').forEach(termEl => {
    const name = termEl.querySelector('.term-name')?.textContent;
    const showTerm = (termVal === 'all' || name === termVal);
    termEl.hidden = !showTerm;
    if (!showTerm) return;

    termEl.querySelectorAll('tbody tr').forEach(tr => {
      const text = tr.innerText.toLowerCase();
      const statusChip = tr.querySelector('.pill')?.textContent.toLowerCase() || '';
      const matchesText = !q || text.includes(q);

      let matchesStatus = true;
      if (statusVal !== 'all') {
        matchesStatus = statusChip.includes(statusVal);
      }
      tr.hidden = !(matchesText && matchesStatus);
    });

    // Also filter upcoming list items
    termEl.querySelectorAll('.upcoming-item').forEach(li => {
      const text = li.innerText.toLowerCase();
      const matchesText = !q || text.includes(q);
      const matchesStatus = (statusVal === 'all' || statusVal === 'upcoming');
      li.hidden = !(matchesText && matchesStatus);
    });
  });
}

/* Export PDF */
async function exportPdf() {
  const { jsPDF } = window.jspdf;
  const pdf = new jsPDF('p', 'pt', 'a4');
  const canvas = await html2canvas(document.body, { scale: 2, useCORS: true });
  const img = canvas.toDataURL('image/png');
  const pw = pdf.internal.pageSize.getWidth();
  const ph = pdf.internal.pageSize.getHeight();
  const iw = pw;
  const ih = canvas.height * (iw / canvas.width);

  let y = 0;
  while (y < ih) {
    pdf.addImage(img, 'PNG', 0, -y, iw, ih);
    y += ph;
    if (y < ih) pdf.addPage();
  }
  pdf.save('Assignments_Archive.pdf');
}

/* Init */
document.addEventListener('DOMContentLoaded', async () => {
  await loadSummary();
  await loadTerms();

  $('#term-filter').addEventListener('change', applyFilters);
  $('#status-filter').addEventListener('change', applyFilters);
  $('#search').addEventListener('input', applyFilters);
  $('#exportPdfBtn').addEventListener('click', exportPdf);
});
