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
    if (deadline && !facts.some(function (f) { return f[0] === "Deadline"; })) {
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
      ? '<a class="btn btn-primary btn-sm" href="' + ER.links.register + '" target="_blank" rel="noopener">Register<span class="sr-only"> for ' + esc(p.title) + "</span></a>"
      : (p.links && p.links.length
        ? '<a class="btn btn-ghost btn-sm" href="' + esc(p.links[0].url) + '" target="_blank" rel="noopener">' + (p.register === false && status.key !== "closed" ? "View form" : "Details") + '<span class="sr-only"> for ' + esc(p.title) + "</span></a>"
        : "");

    return (
      '<article class="pcard" id="' + esc(p.id) + '" data-search="' + esc((p.title + " " + p.kicker + " " + (p.chips || []).join(" ") + " " + (p.summary || "")).toLowerCase()) + '" data-open="' + (isOpen(p) ? "1" : "0") + '">' +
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
    var items = ER.programs.filter(function (p) { return p.collection === collection; });
    var uid = "pb-" + collection;

    var chips = ['<button type="button" class="chip is-active" data-cat="all" aria-pressed="true">All</button>']
      .concat(cats.map(function (c) {
        var n = items.filter(function (p) { return p.cat === c.key; }).length;
        return '<button type="button" class="chip" data-cat="' + c.key + '" aria-pressed="false">' + esc(c.label) + ' <span class="chip-count">' + n + "</span></button>";
      })).join("");

    var toolbar =
      '<div class="browser-bar" role="search">' +
        '<div class="wrap browser-bar-inner">' +
          '<div class="browser-search">' +
            '<label class="sr-only" for="' + uid + '-q">Search programs</label>' +
            '<input id="' + uid + '-q" type="search" placeholder="Search by name, age or grade" autocomplete="off">' +
          "</div>" +
          '<div class="chip-row" role="group" aria-label="Filter by category">' + chips + "</div>" +
          '<label class="toggle"><input type="checkbox" id="' + uid + '-open"><span class="toggle-track" aria-hidden="true"></span>Open for registration</label>' +
        "</div>" +
      "</div>";

    var sections = cats.map(function (c) {
      var catItems = items.filter(function (p) { return p.cat === c.key; });
      if (!catItems.length) { return ""; }
      return (
        '<section class="pgroup" data-cat="' + c.key + '" aria-labelledby="' + uid + "-" + c.key + '">' +
          '<div class="pgroup-head">' +
            '<h2 class="swoosh" id="' + uid + "-" + c.key + '">' + esc(c.label) + "</h2>" +
            '<p class="pgroup-count"><span data-count>' + catItems.length + "</span> programs</p>" +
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
        '<div class="browser-empty" hidden><h2>No programs match</h2><p>Try a different search, or clear the filters.</p><button type="button" class="btn btn-ghost" data-reset>Clear filters</button></div>' +
      "</div>"
    );

    var $q = $root.find("#" + uid + "-q");
    var $open = $root.find("#" + uid + "-open");
    var activeCat = "all";

    function apply() {
      var term = $.trim($q.val()).toLowerCase();
      var onlyOpen = $open.is(":checked");
      var total = 0;
      $root.find(".pgroup").each(function () {
        var $g = $(this);
        var shown = 0;
        var catMatch = activeCat === "all" || $g.data("cat") === activeCat;
        $g.find(".pcard").each(function () {
          var $c = $(this);
          var ok = catMatch &&
            (!term || $c.attr("data-search").indexOf(term) !== -1) &&
            (!onlyOpen || $c.attr("data-open") === "1");
          $c.prop("hidden", !ok);
          if (ok) { shown++; }
        });
        $g.prop("hidden", shown === 0);
        $g.find("[data-count]").text(shown);
        total += shown;
      });
      $root.find(".browser-empty").prop("hidden", total !== 0);
      $root.find("[data-live]").text(total + (total === 1 ? " program" : " programs") + " shown");
    }

    $root.on("click", ".chip", function () {
      activeCat = $(this).data("cat");
      $root.find(".chip").removeClass("is-active").attr("aria-pressed", "false");
      $(this).addClass("is-active").attr("aria-pressed", "true");
      apply();
    });
    $q.on("input", apply);
    $open.on("change", apply);
    $root.on("click", "[data-reset]", function () {
      $q.val("");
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

  /* ------------------------------------------------- home blocks ---- */
  function initOpenNow($root) {
    var open = ER.programs.filter(isOpen).sort(function (a, b) {
      var da = parseDate(a.deadline) || parseDate(a.end) || new Date(2100, 0, 1);
      var db = parseDate(b.deadline) || parseDate(b.end) || new Date(2100, 0, 1);
      return da - db;
    }).slice(0, 8);
    if (!open.length) {
      $root.html('<p class="muted">Nothing is open for registration right now. Check back soon or follow us on Facebook.</p>');
      return;
    }
    $root.html(open.map(renderCard).join(""));
  }

  function allEvents() {
    var list = [];
    ER.programs.forEach(function (p) {
      (p.calendar || []).forEach(function (e) {
        list.push({ date: e.date, title: e.title || p.title, time: e.time, where: e.where, collection: p.collection, id: p.id, type: p.collection });
      });
      if (p.deadline) {
        list.push({ date: p.deadline, title: p.title + " - registration deadline", collection: p.collection, id: p.id, type: "deadline" });
      }
    });
    return list.sort(function (a, b) {
      return a.date < b.date ? -1 : a.date > b.date ? 1 : (a.time || "").localeCompare(b.time || "");
    });
  }

  var PAGE_FOR = { sports: "Sports.aspx", activities: "Activities.aspx", events: "SpecialEvents.aspx" };
  var TYPE_LABEL = { sports: "Sports", activities: "Activities", events: "Special Events", deadline: "Deadline" };

  function eventRow(e) {
    var d = parseDate(e.date);
    return (
      '<li class="agenda-item agenda-item--' + e.type + '">' +
        '<time class="agenda-date" datetime="' + e.date + '"><span>' + MON[d.getMonth()] + "</span><strong>" + d.getDate() + "</strong></time>" +
        '<div class="agenda-text">' +
          '<a href="' + PAGE_FOR[e.collection] + "#" + e.id + '">' + esc(e.title) + "</a>" +
          '<p>' + esc(DAYS[d.getDay()]) + (e.time ? " &middot; " + esc(e.time) : "") + (e.where ? " &middot; " + esc(e.where) : "") + "</p>" +
        "</div>" +
        '<span class="agenda-tag">' + TYPE_LABEL[e.type] + "</span>" +
      "</li>"
    );
  }

  function initUpcoming($root) {
    var limit = +$root.data("limit") || 5;
    var seen = {};
    var upcoming = allEvents().filter(function (e) {
      if (parseDate(e.date) < today) { return false; }
      var key = e.id + e.type;
      if (e.id === "pinochle" && seen[key]) { return false; }
      seen[key] = true;
      return true;
    }).slice(0, limit);
    $root.html(upcoming.length ? upcoming.map(eventRow).join("") : '<li class="muted">No upcoming dates posted yet.</li>');
  }

  /* ---------------------------------------------------- calendar ---- */
  function initCalendar($root) {
    var events = allEvents();
    var view = new Date(today.getFullYear(), today.getMonth(), 1);
    var selected = toIso(today);
    var hiddenTypes = {};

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
            ["sports", "activities", "events", "deadline"].map(function (t) {
              return '<button type="button" class="chip is-active chip--' + t + '" data-type="' + t + '" aria-pressed="true"><span class="dot" aria-hidden="true"></span>' + TYPE_LABEL[t] + "</button>";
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
          (dayEvents.length ? '<span class="cal-peek" aria-hidden="true">' + esc(dayEvents[0].title) + "</span>" : "") +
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

  /* ------------------------------------------------------- forms ---- */
  function initForms($root) {
    $root.html(ER.forms.map(function (g) {
      return (
        '<section class="form-group">' +
          '<h2 class="swoosh">' + esc(g.group) + "</h2>" +
          '<ul class="form-list">' + g.items.map(function (f) {
            return (
              "<li>" +
                '<a href="' + ER.doc(f.file) + '" target="_blank" rel="noopener">' +
                  '<span class="form-icon" aria-hidden="true">PDF</span>' +
                  '<span class="form-text"><strong>' + esc(f.title) + "</strong>" + (f.note ? "<small>" + esc(f.note) + "</small>" : "") + "</span>" +
                  '<span class="form-go" aria-hidden="true">&#8599;</span>' +
                  '<span class="sr-only"> (PDF, opens in a new tab)</span>' +
                "</a>" +
              "</li>"
            );
          }).join("") + "</ul>" +
        "</section>"
      );
    }).join(""));
  }

  /* --------------------------------------- email-composer forms ---- */
  function initMailForm($form) {
    $form.on("submit", function (e) {
      e.preventDefault();
      var form = this;
      if (!form.checkValidity()) { form.reportValidity(); return; }
      var to = $form.data("mailto");
      var subject = $form.data("subject") || "Website message";
      var body = $form.find("[name]").map(function () {
        var $f = $(this);
        var label = $.trim($form.find('label[for="' + this.id + '"]').text()) || this.name;
        return label + ": " + $f.val();
      }).get().join("\n");
      window.location.href = "mailto:" + to + "?subject=" + encodeURIComponent(subject) + "&body=" + encodeURIComponent(body);
      $form.find("[data-status]").text("Your email app should open with the message filled in. If it doesn't, email " + to + " or call 785-726-3718.");
    });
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
    $(".program-browser").each(function () { initBrowser($(this)); });
    $("[data-render='open-now']").each(function () { initOpenNow($(this)); });
    $("[data-render='upcoming']").each(function () { initUpcoming($(this)); });
    $("[data-render='calendar']").each(function () { initCalendar($(this)); });
    $("[data-render='forms']").each(function () { initForms($(this)); });
    $("form[data-mailto]").each(function () { initMailForm($(this)); });
  });
})(jQuery, window.ER);
