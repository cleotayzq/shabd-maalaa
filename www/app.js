// www/app.js
// Requires: jQuery, jQuery UI, html2canvas
(function() {

  // Make all .tile elements draggable within #board
  function makeDraggable() {
    var $tiles = $('.tile');
    if (!$tiles.length) return;

    try { $tiles.draggable('destroy'); } catch (e) {}

    $tiles.draggable({
      containment: '#board',
      scroll: false,
      stop: function(event, ui) {
        var id = this.id || null;
        if (!id) return;
        var pos = ui && ui.position ? ui.position : $(this).position();
        // Send event to server
        Shiny.setInputValue('drag_event', {
          id: id,
          left: Math.round(pos.left),
          top: Math.round(pos.top),
          nonce: Math.random()
        }, { priority: 'event' });
      }
    });
  }

  // Report board size to server for responsive placement
  function reportBoardSize() {
    var el = document.getElementById('board');
    if (!el || !window.Shiny) return;
    var rect = el.getBoundingClientRect();
    Shiny.setInputValue('board_size', {
      width: Math.round(rect.width),
      height: Math.round(rect.height),
      nonce: Math.random()
    }, { priority: 'event' });
  }

  // Clamp any tiles that might have wandered out of bounds
  function clampTilesIntoBoard() {
    var board = document.getElementById('board');
    if (!board) return;
    var bw = board.clientWidth, bh = board.clientHeight;
    $('.tile').each(function() {
      var $t = $(this);
      var w = $t.outerWidth(), h = $t.outerHeight();
      var left = parseInt($t.css('left'), 10) || 0;
      var top  = parseInt($t.css('top'), 10) || 0;
      var maxLeft = Math.max(0, bw - w - 2);
      var maxTop  = Math.max(0, bh - h - 2);
      var newLeft = Math.min(Math.max(0, left), maxLeft);
      var newTop  = Math.min(Math.max(0, top), maxTop);
      if (newLeft !== left || newTop !== top) {
        $t.css({ left: newLeft + 'px', top: newTop + 'px' });
        // Keep server in sync
        if (window.Shiny) {
          Shiny.setInputValue('drag_event', {
            id: this.id,
            left: Math.round(newLeft),
            top: Math.round(newTop),
            nonce: Math.random()
          }, { priority: 'event' });
        }
      }
    });
  }

  // Save only the bottom 75% of #board, at higher resolution
  function downloadBoardAsPNG() {
    var el = document.getElementById('board');
    if (!el) return;
  
    html2canvas(el, {
      backgroundColor: null,   // keep your board's background
      scale: 3,                // higher res (try 2–4 depending on file size)
      useCORS: true
    }).then(function(fullCanvas) {
      var h = fullCanvas.height;
      var w = fullCanvas.width;
  
      // Crop rectangle: bottom 75% of the rendered canvas
      var cropY = Math.floor(h * 0.25);
      var cropH = h - cropY;   // equals 75% of original height
      var cropW = w;
  
      // Create a new canvas and draw the cropped region
      var out = document.createElement('canvas');
      out.width = cropW;
      out.height = cropH;
  
      var ctx = out.getContext('2d');
      // drawImage(image, sx, sy, sWidth, sHeight, dx, dy, dWidth, dHeight)
      ctx.drawImage(fullCanvas, 0, cropY, cropW, cropH, 0, 0, cropW, cropH);
  
      var dataURL = out.toDataURL('image/png');
      var link = document.createElement('a');
      var ts = new Date().toISOString().replace(/[:.]/g, '-');
      link.download = 'board-bottom75-' + ts + '.png';
      link.href = dataURL;
      document.body.appendChild(link);
      link.click();
      document.body.removeChild(link);
    }).catch(function(err) {
      console.error('Failed to capture board:', err);
      if (window.Shiny) {
        Shiny.setInputValue('save_error', { msg: String(err), nonce: Math.random() }, { priority: 'event' });
      }
    });
  }
  
  // On initial connection
  $(document).on('shiny:connected', function() {
    makeDraggable();
    reportBoardSize();
    setTimeout(reportBoardSize, 0);
  
    // Activate tooltip
    $(document).tooltip({
      items: '.tile',
      track: true,
      classes: { 'ui-tooltip': 'tile-tooltip' },
      show: { delay: 80 },
      hide: { delay: 80 },
      position: { my: 'left+12 center', at: 'right center', collision: 'flipfit' }
    });
  });
  
  // If you ever fully destroy/reload the UI, you can refresh:
  // $(document).tooltip('refresh');

  // Rebind after tiles render
  $(document).on('shiny:value', function(evt) {
    if (evt.name && evt.name.endsWith('tiles_ui')) {
      setTimeout(function() {
        makeDraggable();
        clampTilesIntoBoard();
      }, 0);
    }
  });

  // Update on window resize
  window.addEventListener('resize', function() {
    clearTimeout(window.__boardSizeTO);
    window.__boardSizeTO = setTimeout(function() {
      reportBoardSize();
      clampTilesIntoBoard();
    }, 150);
  });

  // Save button
  $(document).on('click', '#save_png', downloadBoardAsPNG);
})();