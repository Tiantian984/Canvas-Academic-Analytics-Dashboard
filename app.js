const API = {
  summary: '/api/summary',
  terms: '/api/terms',
};

// revise4 charts
function renderScoreChart(courses) {
  const ctx = document.getElementById('scoreChart');

  const labels = courses.map(course => course.name);
  const data = courses.map(course => course.score ?? 0);

  new Chart(ctx, {
    type: 'bar',
    data: {
      labels: labels,
      datasets: [{
        label: 'Course Scores',
        data: data,
        backgroundColor: 'rgba(54, 162, 235, 0.6)',
        borderColor: 'rgba(54, 162, 235, 1)',
        borderWidth: 1
      }]
    },
    options: {//revise6
      plugins: {
        title: {
          display: true,
          text: 'Course Score Chart'
        },
        legend: {
          display: false
        }
      },
      scales: {
          x: {//revise7
            ticks: {
              display: false
            },
            grid: {
              display: false // （可选）隐藏 x 轴的网格线
            }
          },//revise7
        y: {
          beginAtZero: true,
          max: 100
        }//revise6
      }
    }
  });
}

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

//revise5
async function loadTerms() {
  const terms = await fetchData(API.terms);
  const termsContainer = document.getElementById('terms');
  termsContainer.innerHTML = ''; // Clear existing content

  if (terms) {
    const allCourses = terms.flatMap(term => term.courses || []);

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
            ${term.courses.map((course) => `
              <tr>
                <td>${course.name ?? '—'}</td>
                <td class="grade ${getGradeClass(course.grade)}">${course.grade ?? '—'}</td>
                <td>${course.gpa ?? '—'}</td>
                <td>${course.score ?? '—'}</td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      `;
      termsContainer.appendChild(termElement);
      const rows = termElement.querySelectorAll('tbody tr');
      rows.forEach((row, index) => {
        if (index % 2 === 0) { 
          const courseCell = row.querySelector('.clickable-course');
          const noteRow = rows[index + 1];
          const form = noteRow.querySelector('.note-form');
          const textarea = noteRow.querySelector('.note-textarea');
          const courseKey = courseCell.textContent.trim();

         
          courseCell.addEventListener('click', () => {
            noteRow.style.display = noteRow.style.display === 'none' ? 'table-row' : 'none';
            textarea.value = localStorage.getItem(`note-${courseKey}`) || '';
          });

         
          form.addEventListener('submit', (e) => {
            e.preventDefault();
            localStorage.setItem(`note-${courseKey}`, textarea.value);
            alert('Note saved!');
          });
        }
      });
            

    });

    renderScoreChart(allCourses);  // revise5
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
