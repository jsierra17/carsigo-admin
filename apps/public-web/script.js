// CarSiGo public site — vanilla JS, no frameworks, no Firebase.
(function () {
  'use strict';

  // Mobile navigation toggle.
  var toggle = document.getElementById('navToggle');
  var nav = document.getElementById('siteNav');

  if (toggle && nav) {
    toggle.addEventListener('click', function () {
      var open = nav.classList.toggle('open');
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    });

    // Close the menu after choosing a section (anchor navigation).
    nav.addEventListener('click', function (event) {
      if (event.target.tagName === 'A') {
        nav.classList.remove('open');
        toggle.setAttribute('aria-expanded', 'false');
      }
    });
  }

  // Download button: placeholder until the Play Store listing exists.
  var download = document.getElementById('downloadBtn');
  if (download) {
    download.addEventListener('click', function (event) {
      event.preventDefault();
      window.alert('La app estará disponible próximamente en Google Play.');
    });
  }
})();
