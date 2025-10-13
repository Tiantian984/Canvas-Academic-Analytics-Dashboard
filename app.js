const API = {
  summary: '/api/summary',
  terms: '/api/terms',
};

async function fetchData(url) {
  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error(`Error: ${response.status}`);
    return await response.json();
  } catch (error) {
    console.error(`Failed to fetch ${url}:`, error);
    return null;
  }
}

async function loadSummary() {
  const summary = await fetchData(API.summary);
  if (summary) {
    document.getElementById('total-courses').textContent = summary.total_courses || 0;
    document.getElementById('avg-gpa').textContent = summary.avg_gpa
      ? summary.avg_gpa.toFixed(2)
      : '—';
    document.getElementById('avg-score').textContent = summary.avg_score
      ? summary.avg_score.toFixed(1)
      : '—';
  }
}

async function loadTerms() {
  const terms = await fetchData(API.terms);
  const termsContainer = document.getElementById('terms');
  termsContainer.innerHTML = ''; // Clear existing content

  if (terms) {
    terms.forEach((term) => {
      const termElement = document.createElement('section');
      termElement.classList.add('term');
      termElement.innerHTML = `
        <h3>${term.term_name}</h3>
        <div class="term-stats">
          <p>Term GPA: ${term.term_gpa || '—'}</p>
          <p>Term Average Score: ${term.term_avg || '—'}</p>
        </div>
        <table class="courses-table">
          <thead>
            <tr>
              <th>Course Name</th>
              <th>Grade</th>
              <th>GPA</th>
              <th>Score</th>
            </tr>
          </thead>
          <tbody>
  ${term.courses
    .map(
      (course) => `
    <tr>
      <td>${course.name ?? '—'}</td>
      <td class="grade ${getGradeClass(course.grade)}">${course.grade ?? '—'}</td>
      <td>${course.gpa ?? '—'}</td>
      <td>${course.score ?? '—'}</td>
    </tr>
  `
    )
    .join('')}
</tbody>
        </table>
      `;
      termsContainer.appendChild(termElement);
    });
  }
}

function getGradeClass(grade) {
  if (typeof grade !== 'string') return 'grade-other';
  const g = grade.toUpperCase();
  if (g.startsWith('A')) return 'grade-a';
  if (g.startsWith('B')) return 'grade-b';
  if (g.startsWith('C')) return 'grade-c';
  return 'grade-other';
}

document.addEventListener('DOMContentLoaded', async () => {
  await loadSummary();
  await loadTerms();
});

//Export PDF hit button event
document.getElementById('exportPdfBtn').addEventListener('click', async () => {
  try {
    const res = await fetch('/api/export_pdf');
    if (!res.ok) throw new Error(`Request failed: ${res.status}`);
    const data = await res.json();

    if (data.download_url) {
      window.open(data.download_url, '_blank');
    } else {
      alert(data.error || 'Failed to generate transcript.');
    }
  } catch (err) {
    console.error('Export PDF error:', err);
    alert('Error exporting PDF: ' + err.message);
  }
});
