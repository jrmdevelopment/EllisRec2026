/* EllisRec2026 - site behavior (requires jQuery 3.x and programs-data.js) */
(function ($, ER) {
  "use strict";

  var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
  var MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

  var today = new Date();
  today.setHours(0, 0, 0, 0);

  function parseDate(iso) {
    if (!iso) { return null; }
    var p = iso.split("-");
    return new Date(+p[0], +p[1] - 1, +p[2]);
  }

  function toIso(d) {
    return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2);
  }

  function shortDate(d) {
    return MON[d.getMonth()] + " " + d.getDate();
  }

  function esc(value) {
    return $("<div>").text(value == null ? "" : String(value)).html();
  }

  /* ---------------------------------------------- status badges ---- */
  function getStatus(p) {
    var opens = parseDate(p.opens);
    var deadline = parseDate(p.deadline);
    var late = parseDate(p.late);
    var end = parseDate(p.end);

    if (p.status) {
      if (end && today > end && p.status !== "ongoing") { return p.next ? { key: "next", label: "Returns " + p.next } : { key: "closed", label: "Season Complete" }; }
      return {
        open: { key: "open", label: "Registration Open" },
        ongoing: { key: "open", label: "Ongoing" },
        session: { key: "session", label: "In Season" },
        closed: { key: "closed", label: "Registration Closed" }
      }[p.status];
    }
    if (opens && today < opens) { return { key: "coming", label: "Opens " + shortDate(opens) }; }
    if (deadline && today <= deadline) {
      var daysLeft = Math.round((deadline - today) / 86400000);
      return daysLeft <= 14 ? { key: "closing", label: "Closing Soon" } : { key: "open", label: "Registration Open" };
    }
    if (late && today <= late) { return { key: "closing", label: "Late Registration" }; }
    if (end && today <= end) {
      if (p.kind === "event") { return { key: "session", label: "Coming Up" }; }
      return deadline ? { key: "session", label: "In Season" } : { key: "open", label: "Registration Open" };
    }
    if (p.next) { return { key: "next", label: "Returns " + p.next }; }
    return { key: "closed", label: "Registration Closed" };
  }

  function isOpen(p) {
    var key = getStatus(p).key;
    return key === "open" || key === "closing";
  }

  /* ------------------------------------------------- card markup ---- */
  function renderCard(p) {
    var status = getStatus(p);
    var deadline = parseDate(p.deadline);
    var facts = (p.facts || []).slice();
    if (deadline && p.kind !== "event" && !facts.some(function (f) { return f[0] === "Deadline"; })) {
      facts.unshift(["Deadline", shortDate(deadline) + ", " + deadline.getFullYear()]);
    }

    var media = p.img
      ? '<img src="' + esc(p.img) + '" alt="" loading="lazy" style="object-position:' + esc(p.imgPos || "50% 50%") + '">'
      : '<span class="pcard-media-word" aria-hidden="true">' + esc(p.kicker) + "</span>";

    var chips = (p.chips || []).map(function (c) { return "<li>" + esc(c) + "</li>"; }).join("");
    var factRows = facts.map(function (f) {
      return "<div><dt>" + esc(f[0]) + "</dt><dd>" + esc(f[1]) + "</dd></div>";
    }).join("");
    var links = (p.links || []).map(function (l) {
      return '<li><a href="' + esc(l.url) + '" target="_blank" rel="noopener">' + esc(l.label) + "</a></li>";
    }).join("");

    var canRegister = p.register !== false && (status.key === "open" || status.key === "closing");
    var action = canRegister
      ? '<a class="btn btn-primary btn-sm" href="' + esc(p.registerUrl || ER.links.register) + '" target="_blank" rel="noopener">Register<span class="sr-only"> for ' + esc(p.title) + "</span></a>"
      : (p.links && p.links.length
        ? '<a class="btn btn-ghost btn-sm" href="' + esc(p.links[0].url) + '" target="_blank" rel="noopener">' + (p.register === false && status.key !== "closed" ? "View form" : "Details") + '<span class="sr-only"> for ' + esc(p.title) + "</span></a>"
        : "");

    return (
      '<article class="pcard" id="' + esc(p.id) + '" data-open="' + (isOpen(p) ? "1" : "0") + '"' + (p.free ? ' data-free="1"' : "") + '>' +
        '<div class="pcard-media' + (p.img ? "" : " pcard-media--word") + '">' + media +
          '<span class="badge badge--' + status.key + '">' + esc(status.label) + "</span>" +
        "</div>" +
        '<div class="pcard-body">' +
          '<p class="pcard-kicker">' + esc(p.kicker) + "</p>" +
          '<h3 class="pcard-title">' + esc(p.title) + "</h3>" +
          (chips ? '<ul class="pcard-chips" aria-label="Who it is for">' + chips + "</ul>" : "") +
          (p.summary ? '<p class="pcard-summary">' + esc(p.summary) + "</p>" : "") +
          (factRows ? '<dl class="pcard-facts">' + factRows + "</dl>" : "") +
          (links ? '<ul class="pcard-links">' + links + "</ul>" : "") +
        "</div>" +
        '<div class="pcard-foot">' +
          '<p class="pcard-price' + (/^(\$|free)/i.test(p.fee) ? "" : " pcard-price--text") + '"><span class="sr-only">Cost: </span>' + esc(p.fee) +
            (p.feeNote ? '<small>' + esc(p.feeNote) + "</small>" : "") + "</p>" +
          action +
        "</div>" +
      "</article>"
    );
  }

  /* --------------------------------------------- program browser ---- */
  function initBrowser($root) {
    var collection = $root.data("collection");
    var cats = ER.collections[collection] || [];
    // data-source names a <script type="application/json"> written by ProgramBrowser.ascx from Jarvis.
    // Those programs are all open for registration, so the "Open for registration" switch is not shown.
    var source = $root.data("source");
    var items = (function () { try { return JSON.parse($("#" + source).text() || "[]"); } catch (e) { return []; } })();
    var uid = "pb-" + collection;

    if (source && !items.length) {
      $root.html('<div class="wrap browser-results"><p class="muted">Nothing is open for registration right now. Check back soon or follow us on <a href="' + ER.links.facebook + '" target="_blank" rel="noopener">Facebook</a>.</p></div>');
      return;
    }

    var chips = ['<button type="button" class="chip is-active" data-cat="all" aria-pressed="true">All</button>']
      .concat(cats.filter(function (c) { return !c.only; }).map(function (c) {
        var n = items.filter(function (p) { return c.flag ? p[c.key] : p.cat === c.key; }).length;
        // noCount: no number on the chip (50+ and Free also have Jarvis web text, so cards are not the whole story)
        return '<button type="button" class="chip" data-cat="' + c.key + '" aria-pressed="false">' + esc(c.label) +
          (c.noCount ? "" : ' <span class="chip-count">' + n + "</span>") + "</button>";
      })).join("");

    var toolbar =
      '<div class="browser-bar">' +
        '<div class="wrap browser-bar-inner">' +
          '<div class="chip-row" role="group" aria-label="Filter by category">' + chips + "</div>" +
          (source ? "" : '<label class="toggle"><input type="checkbox" id="' + uid + '-open"><span class="toggle-track" aria-hidden="true"></span>Open for registration</label>') +
        "</div>" +
      "</div>";

    var sections = cats.filter(function (c) { return !c.flag; }).map(function (c) {
      var catItems = items.filter(function (p) { return p.cat === c.key; });
      if (!catItems.length) { return ""; }
      var noun = c.noun || "program";
      return (
        '<section class="pgroup" data-cat="' + c.key + '"' + (c.only ? ' data-only="' + c.only + '" hidden' : "") +
          ' data-noun="' + noun + '" aria-labelledby="' + uid + "-" + c.key + '">' +
          '<div class="pgroup-head">' +
            '<h2 class="swoosh" id="' + uid + "-" + c.key + '">' + esc(c.label) + "</h2>" +
            '<p class="pgroup-count"><span data-count>' + catItems.length + " " + noun + (catItems.length === 1 ? "" : "s") + "</span></p>" +
          "</div>" +
          '<div class="card-grid">' + catItems.map(renderCard).join("") + "</div>" +
        "</section>"
      );
    }).join("");

    $root.html(
      toolbar +
      '<div class="wrap browser-results">' +
        '<p class="sr-only" aria-live="polite" data-live></p>' +
        sections +
        '<div class="browser-empty" hidden><h2>No programs match</h2><p>Try a different category, or clear the filters.</p><button type="button" class="btn btn-ghost" data-reset>Clear filters</button></div>' +
      "</div>"
    );

    var $open = $root.find("#" + uid + "-open");
    var activeCat = "all";
    var flags = cats.filter(function (c) { return c.flag; }).map(function (c) { return c.key; });

    function apply() {
      var onlyOpen = $open.is(":checked");
      var total = 0;
      $root.find(".pgroup").each(function () {
        var $g = $(this);
        var shown = 0;
        var flag = flags.indexOf(activeCat) !== -1;
        var only = $g.attr("data-only");
        var catMatch = only ? activeCat === only : (flag || activeCat === "all" || $g.data("cat") === activeCat);
        $g.find(".pcard").each(function () {
          var $c = $(this);
          var ok = catMatch && (!onlyOpen || $c.attr("data-open") === "1") && (!flag || $c.attr("data-" + activeCat) === "1");
          $c.prop("hidden", !ok);
          if (ok) { shown++; }
        });
        $g.prop("hidden", shown === 0);
        $g.find("[data-count]").text(shown + " " + $g.attr("data-noun") + (shown === 1 ? "" : "s"));
        total += shown;
      });
      // Jarvis web text sections next to the browser (Activities.aspx data-chip-text) show only under their chip,
      // after its cards. A chip with web text never shows "No programs match".
      var $text = $root.siblings("[data-chip-text]");
      $text.each(function () { $(this).prop("hidden", $(this).attr("data-chip-text") !== activeCat); });
      var hasText = $text.filter('[data-chip-text="' + activeCat + '"]').length > 0;
      $root.find(".browser-empty").prop("hidden", total !== 0 || hasText);
      $root.find("[data-live]").text(total + (total === 1 ? " program" : " programs") + " shown");
    }

    $root.on("click", ".chip", function () {
      activeCat = $(this).data("cat");
      $root.find(".chip").removeClass("is-active").attr("aria-pressed", "false");
      $(this).addClass("is-active").attr("aria-pressed", "true");
      apply();
    });
    $open.on("change", apply);
    $root.on("click", "[data-reset]", function () {
      $open.prop("checked", false);
      $root.find('.chip[data-cat="all"]').trigger("click");
    });

    var hash = window.location.hash.replace("#", "");
    if (hash && $root.find('.chip[data-cat="' + hash + '"]').length) {
      $root.find('.chip[data-cat="' + hash + '"]').trigger("click");
    } else if (hash && document.getElementById(hash)) {
      var $card = $("#" + hash).addClass("is-target");
      setTimeout(function () { $card[0].scrollIntoView({ block: "center" }); }, 50);
    }
  }

  var TYPE_LABEL = { game: "Game", practice: "Practice", "class": "Class", reserved: "Reserved", deadline: "Deadline" };
  var TYPE_FILTER = { game: "Games", practice: "Practices", "class": "Classes", reserved: "Reserved", deadline: "Deadlines" };

  function eventRow(e) {
    var d = parseDate(e.date);
    return (
      '<li class="agenda-item agenda-item--' + e.type + '">' +
        '<time class="agenda-date" datetime="' + e.date + '"><span>' + MON[d.getMonth()] + "</span><strong>" + d.getDate() + "</strong></time>" +
        '<div class="agenda-text">' +
          "<strong>" + esc(e.title) + "</strong>" +
          '<p>' + esc(DAYS[d.getDay()]) + (e.time ? " &middot; " + esc(e.time) : "") + (e.where ? " &middot; " + esc(e.where) : "") + "</p>" +
        "</div>" +
        '<span class="agenda-tag">' + TYPE_LABEL[e.type] + "</span>" +
      "</li>"
    );
  }

  /* ---------------------------------------------------- calendar ---- */
  function initCalendar($root) {
    // data-source names a <script type="application/json"> written by Calendar.aspx, sorted by start time.
    var events = [];
    try { events = JSON.parse($("#" + $root.data("source")).text() || "[]"); } catch (e) { events = []; }
    var view = new Date(today.getFullYear(), today.getMonth(), 1);
    var selected = toIso(today);
    var hiddenTypes = {};
    // Optional: data-types = filters to offer; data-peek = event field shown in each day square.
    var types = $root.data("types") ? $root.data("types").split(",") : Object.keys(TYPE_FILTER);
    var peek = $root.data("peek") || "title";

    $root.html(
      '<div class="cal">' +
        '<div class="cal-main">' +
          '<div class="cal-head">' +
            '<button type="button" class="icon-btn" data-nav="-1" aria-label="Previous month">&#8592;</button>' +
            '<h2 class="cal-title" aria-live="polite"></h2>' +
            '<button type="button" class="icon-btn" data-nav="1" aria-label="Next month">&#8594;</button>' +
            '<button type="button" class="btn btn-ghost btn-sm" data-today>Today</button>' +
          "</div>" +
          '<div class="chip-row cal-legend" role="group" aria-label="Show on calendar">' +
            types.map(function (t) {
              return '<button type="button" class="chip is-active chip--' + t + '" data-type="' + t + '" aria-pressed="true"><span class="dot" aria-hidden="true"></span>' + TYPE_FILTER[t] + "</button>";
            }).join("") +
          "</div>" +
          '<table class="cal-grid"><thead><tr>' + DAYS.map(function (d) { return '<th scope="col">' + d + "</th>"; }).join("") + "</tr></thead><tbody></tbody></table>" +
        "</div>" +
        '<aside class="cal-side" aria-labelledby="cal-day-title">' +
          '<h2 id="cal-day-title" class="cal-day-title"></h2>' +
          '<ul class="agenda" data-day></ul>' +
          '<h3 class="cal-sub">Rest of the month</h3>' +
          '<ul class="agenda agenda--compact" data-month></ul>' +
        "</aside>" +
      "</div>"
    );

    function visible(e) { return !hiddenTypes[e.type]; }

    function draw() {
      var y = view.getFullYear();
      var m = view.getMonth();
      $root.find(".cal-title").text(MONTHS[m] + " " + y);
      var first = new Date(y, m, 1).getDay();
      var daysIn = new Date(y, m + 1, 0).getDate();
      var html = "<tr>";
      var cell;
      for (cell = 0; cell < first; cell++) { html += '<td class="cal-empty"></td>'; }
      for (var day = 1; day <= daysIn; day++, cell++) {
        if (cell && cell % 7 === 0) { html += "</tr><tr>"; }
        var iso = toIso(new Date(y, m, day));
        var dayEvents = events.filter(function (e) { return e.date === iso && visible(e); });
        var dots = dayEvents.slice(0, 4).map(function (e) { return '<span class="dot dot--' + e.type + '"></span>'; }).join("");
        var cls = ["cal-day"];
        if (iso === toIso(today)) { cls.push("is-today"); }
        if (iso === selected) { cls.push("is-selected"); }
        if (dayEvents.length) { cls.push("has-events"); }
        var label = MONTHS[m] + " " + day + ", " + (dayEvents.length ? dayEvents.length + (dayEvents.length === 1 ? " event" : " events") : "no events");
        html += '<td><button type="button" class="' + cls.join(" ") + '" data-date="' + iso + '" aria-label="' + label + '"' + (iso === selected ? ' aria-current="date"' : "") + '>' +
          '<span class="cal-num">' + day + "</span>" +
          '<span class="cal-dots" aria-hidden="true">' + dots + "</span>" +
          (dayEvents.length ? '<span class="cal-peek" aria-hidden="true">' + esc(dayEvents[0][peek]) + "</span>" : "") +
          "</button></td>";
      }
      while (cell % 7 !== 0) { html += '<td class="cal-empty"></td>'; cell++; }
      html += "</tr>";
      $root.find(".cal-grid tbody").html(html);
      drawSide();
    }

    function drawSide() {
      var d = parseDate(selected);
      $root.find(".cal-day-title").text(DAYS[d.getDay()] + ", " + MONTHS[d.getMonth()] + " " + d.getDate());
      var dayList = events.filter(function (e) { return e.date === selected && visible(e); });
      $root.find("[data-day]").html(dayList.length ? dayList.map(eventRow).join("") : '<li class="muted agenda-none">Nothing scheduled this day.</li>');
      var prefix = toIso(view).slice(0, 7);
      var monthList = events.filter(function (e) { return e.date.indexOf(prefix) === 0 && e.date !== selected && visible(e); });
      $root.find("[data-month]").html(monthList.length ? monthList.map(eventRow).join("") : '<li class="muted agenda-none">No other dates this month.</li>');
    }

    $root.on("click", "[data-nav]", function () {
      view = new Date(view.getFullYear(), view.getMonth() + +$(this).data("nav"), 1);
      selected = toIso(view);
      draw();
    });
    $root.on("click", "[data-today]", function () {
      view = new Date(today.getFullYear(), today.getMonth(), 1);
      selected = toIso(today);
      draw();
    });
    $root.on("click", ".cal-day", function () {
      selected = $(this).data("date");
      $root.find(".cal-day").removeClass("is-selected").removeAttr("aria-current");
      $(this).addClass("is-selected").attr("aria-current", "date");
      drawSide();
    });
    $root.on("click", ".cal-legend .chip", function () {
      var t = $(this).data("type");
      hiddenTypes[t] = !hiddenTypes[t];
      $(this).toggleClass("is-active", !hiddenTypes[t]).attr("aria-pressed", String(!hiddenTypes[t]));
      draw();
    });

    draw();
  }

  /* ------------------------------------------- hero slideshow ---- */
  function initSlideshow($root) {
    var $slides = $root.children(".hero-img");
    var count = $slides.length;
    if (count < 2) { return; }
    var interval = +$root.data("interval") || 6000;
    var reduceMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    var current = 0;
    var timer = null;
    var paused = reduceMotion; // don't auto-rotate for people who ask for less motion
    var hovering = false;

    var dots = $slides.map(function (i) {
      return '<button type="button" aria-label="Show photo ' + (i + 1) + " of " + count + '"' + (i === 0 ? ' aria-current="true"' : "") + "></button>";
    }).get().join("");

    var $controls = $(
      '<div class="hero-controls">' +
        '<button type="button" data-step="-1" aria-label="Previous photo">&#8249;</button>' +
        '<button type="button" data-pause></button>' +
        '<div class="hero-dots">' + dots + "</div>" +
        '<button type="button" data-step="1" aria-label="Next photo">&#8250;</button>' +
      "</div>"
    );
    $root.after($controls);
    var $dots = $controls.find(".hero-dots button");
    var $pause = $controls.find("[data-pause]");

    $slides.each(function (i) {
      $(this).attr("aria-hidden", i === 0 ? null : "true");
    });

    function show(i) {
      current = (i + count) % count;
      $slides.removeClass("is-active").attr("aria-hidden", "true");
      $slides.eq(current).addClass("is-active").removeAttr("aria-hidden");
      $dots.removeAttr("aria-current").eq(current).attr("aria-current", "true");
    }

    function stop() { clearInterval(timer); timer = null; }
    function start() {
      stop();
      if (!paused && !hovering && !document.hidden) {
        timer = setInterval(function () { show(current + 1); }, interval);
      }
    }
    function drawPause() {
      $pause.html(paused ? "&#9654;" : "&#10074;&#10074;")
        .attr("aria-label", paused ? "Play slideshow" : "Pause slideshow");
    }

    $controls.on("click", "[data-step]", function () { show(current + +$(this).data("step")); start(); });
    $dots.on("click", function () { show($dots.index(this)); start(); });
    $pause.on("click", function () { paused = !paused; drawPause(); start(); });

    // pause while the pointer is over the hero (like the old site), or keyboard focus is in the controls
    $root.parent().on("mouseenter", function () { hovering = true; stop(); })
      .on("mouseleave", function () { hovering = false; start(); });
    $controls.on("focusin", function () { hovering = true; stop(); })
      .on("focusout", function () { hovering = false; start(); });
    $(document).on("visibilitychange", start);

    drawPause();
    start();
  }

  /* -------------------------------------------------- navigation ---- */
  function initNav() {
    var page = (window.location.pathname.split("/").pop() || "Default.aspx").toLowerCase();
    if (page === "" || page === "index.html") { page = "default.aspx"; }
    $(".site-nav a").each(function () {
      var href = ($(this).attr("href") || "").toLowerCase().split("#")[0];
      if (href === page || href.replace(".aspx", ".html") === page) { $(this).attr("aria-current", "page"); }
    });

    var $toggle = $(".nav-toggle");
    var $nav = $("#site-nav");
    $toggle.on("click", function () {
      var open = $toggle.attr("aria-expanded") !== "true";
      $toggle.attr("aria-expanded", String(open));
      $nav.toggleClass("is-open", open);
    });
    $(document).on("keydown", function (e) {
      if (e.key === "Escape" && $nav.hasClass("is-open")) {
        $toggle.attr("aria-expanded", "false").trigger("focus");
        $nav.removeClass("is-open");
      }
    });
    $(".js-year").text(today.getFullYear());
  }

  $(function () {
    initNav();
    // Form results arrive with a page reload; moving focus to the message makes screen readers read it.
    $(".form-message").first().attr("tabindex", "-1").trigger("focus");
    $("[data-slideshow]").each(function () { initSlideshow($(this)); });
    // Practice Availability: show the schedule as soon as a field or gym is picked. The button stays in the
    // page for browsers without script, and is hidden here.
    $(".facility-picker").each(function () {
      var $form = $(this);
      $form.find("button[type=submit]").prop("hidden", true);
      $form.find("select").on("change", function () { $form.trigger("submit"); });
    });
    $(".program-browser").each(function () { initBrowser($(this)); });
    $("[data-render='calendar']").each(function () { initCalendar($(this)); });
  });
})(jQuery, window.ER);
