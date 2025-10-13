async function fetchData(url) {
  try {
    const res = await fetch(url);
    if (!res.ok) throw new Error(`Failed to fetch: ${res.status}`);
    return await res.json();
  } catch (err) {
    console.error(err);
    return null;
  }
}

// Get the course_id in the URL parameter
function getCourseIdFromUrl() {
  const params = new URLSearchParams(window.location.search);
  return params.get('course_id');
}

// revise1-6
function getAssignmentStatus(a) {
  if (!a.status) return '—';
  if (a.status === 'graded') return ' Graded';
  if (a.status === 'submitted') return ' Submitted';
  if (a.status === 'not_submitted') return ' Not Submitted';
  return a.status; // fallback for unexpected statuses
}

// revise1-5
async function loadAssignments(courseId) {
  const data = await fetchData(`/api/assignments?course_id=${courseId}`);
  //  console.log(' Received data from API:', data); //  debugg for no lists
  if (!data || !data.assignments) {
    document.getElementById('course-title').textContent = 'Course Not Found';
    return;
  }

  const courseName = data.course_name ?? `Course ${courseId}`;
  document.getElementById('course-title').textContent = courseName;

  const list = document.getElementById('assignment-list');
  list.innerHTML = '';

  data.assignments.forEach(a => { 
  console.log('Assignment:', a.name, ' | html_url:', a.html_url, ' | id:', a.id);

    const row = document.createElement('tr');
    row.innerHTML = `
      <td>
        ${
          // a.html_url
          //   ? `<a href="${a.html_url}" target="_blank" class="assignment-link">${a.name}</a>`
          //   : (a.name ?? '-')
          (() => {
           const link = a.html_url || `https://osu.instructure.com/courses/${courseId}/assignments/${a.id}`;
           return `<a href="${link}" target="_blank" class="assignment-link">${a.name}</a>`;
          })()

        }
      </td>
      <td>${a.score ?? '—'}</td>
      <td>${a.out_of ?? '—'}</td>
      <td>${getAssignmentStatus(a)}</td>
    `;
    list.appendChild(row);
  });

  // ====== Draw performance chart ======
  const graded = data.assignments
    .filter(a =>
      a.score !== null &&
      a.out_of &&
      a.out_of > 0 && // Avoid division by zero
      !/bonus|practice|extra/i.test(a.name) // Filter out bonus/practice categories
    );

  if (graded.length > 0) {
    const labels = graded.map(a => a.name);
    const scores = graded.map(a => (a.score / a.out_of) * 100);

    const ctx = document.getElementById('scoreTrend');
    new Chart(ctx, {
      type: 'line',
      data: {
        labels: labels,
        datasets: [{
          label: 'Score Percentage',
          data: scores,
          borderColor: 'rgba(54, 162, 235, 0.8)',
          borderWidth: 2,
          tension: 0.25,
          fill: {
            target: 'origin',
            above: 'rgba(54, 162, 235, 0.1)'
          },
          pointRadius: 3,
        }]
      },
      options: {
        scales: {
          y: { beginAtZero: true, max: 100, title: { display: true, text: 'Score (%)' } },
          x: { title: { display: false, text: 'Assignments' } }
        }
      }
    });
  }

}

document.addEventListener('DOMContentLoaded', () => {
  const courseId = getCourseIdFromUrl();
  if (courseId) {
    loadAssignments(courseId);
  } else {
    document.getElementById('course-title').textContent = 'Invalid Course ID';
  }
});
