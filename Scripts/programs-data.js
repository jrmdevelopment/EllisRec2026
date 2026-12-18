/*
  EllisRec2026 - site settings used by Scripts/site.js
  ------------------------------------------------------------------
  Programs, special events, forms and the calendar all come from Jarvis.
  This file only holds:
    ER.links        - links the scripts put on program cards
    ER.collections  - the filter buttons on Sports.aspx and Activities.aspx
                      (the page passes its collection name to ProgramBrowser.ascx)
*/
var ER = window.ER || {};

ER.links = {
  register: "https://www.jarvisregister.com/default.aspx?org=ellisrec",
  facebook: "https://www.facebook.com/ellisrec.org/"
};

// key: the program's "cat" from ProgramBrowser.ascx. "flag" buttons filter on a program property
// (true/false) instead of being a group of their own. A group with "only" has no button of its own and
// is shown only while that flag button is picked (free special events, under "Free").
ER.collections = {
  sports: [
    { key: "youth", label: "Youth" },
    { key: "adult", label: "Adult" }
  ],
  activities: [
    { key: "event", label: "Free Special Events", only: "free", noun: "event" },
    { key: "youth", label: "Youth" },
    { key: "adult", label: "Adult" },
    { key: "senior", label: "50+", noCount: true },
    { key: "free", label: "Free", flag: true, noCount: true }
  ]
};

window.ER = ER;