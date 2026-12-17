// UI-2b Leave Form: live day count and balance check (NFR-4).
// The backend checks the same rules again; this only gives quick feedback.
(function () {
  const start = document.getElementById('start_date');
  const end = document.getElementById('end_date');
  const reason = document.getElementById('reason');
  const calc = document.getElementById('calc');
  const daysEl = document.getElementById('days');
  const afterEl = document.getElementById('after');
  const errorEl = document.getElementById('client-error');
  const form = start.form;
  const balance = parseFloat(calc.dataset.balance || '0');

  function countDays() {
    if (!start.value || !end.value) return null;
    const a = new Date(start.value + 'T00:00:00');
    const b = new Date(end.value + 'T00:00:00');
    return Math.round((b - a) / 86400000) + 1; // both days included
  }

  function check() {
    const days = countDays();
    let msg = '';
    if (days === null) {
      daysEl.textContent = '–';
      afterEl.textContent = '–';
    } else if (days < 1) {
      msg = '"To" date can\'t be before "From" date.';
      daysEl.textContent = '–';
      afterEl.textContent = '–';
    } else {
      daysEl.textContent = days;
      afterEl.textContent = (balance - days) + ' days';
      if (days > balance) msg = 'Not enough balance: you asked for ' + days + ' days but have ' + balance + ' left.';
    }
    errorEl.textContent = msg;
    errorEl.hidden = !msg;
    return !msg;
  }

  start.addEventListener('change', check);
  end.addEventListener('change', check);
  form.addEventListener('submit', function (e) {
    let ok = check();
    if (ok && !reason.value.trim()) {
      errorEl.textContent = 'Please write a reason.';
      errorEl.hidden = false;
      ok = false;
    }
    if (ok && (!start.value || !end.value)) {
      errorEl.textContent = 'Please choose both dates.';
      errorEl.hidden = false;
      ok = false;
    }
    if (!ok) e.preventDefault();
  });
  check();
})();
