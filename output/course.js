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
    console.log('Assignment raw data:', a); // debugg for no hw status

    const row = document.createElement('tr');
    row.innerHTML = `
      <td>
        ${
          a.id
            // ? `<a href="assignment.html?course_id=${courseId}&assignment_id=${a.id ?? ''}" class="assignment-link">${a.name}</a>`
            ? `<a href="/assignments/${a.id}" class="assignment-link">${a.name}</a>`
            : (a.name ?? '-')
        }
      </td>
      <td>${a.score ?? '—'}</td>
      <td>${a.out_of ?? '—'}</td>
      <td>${getAssignmentStatus(a)}</td>
    `;
    list.appendChild(row);
  });
}


document.addEventListener('DOMContentLoaded', () => {
  const courseId = getCourseIdFromUrl();
  if (courseId) {
    loadAssignments(courseId);
  } else {
    document.getElementById('course-title').textContent = 'Invalid Course ID';
  }
});
