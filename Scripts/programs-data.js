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
// (true/false) instead of being a group of their own.
ER.collections = {
  sports: [
    { key: "youth", label: "Youth" },
    { key: "adult", label: "Adult" }
  ],
  activities: [
    { key: "youth", label: "Youth" },
    { key: "adult", label: "Adult" },
    { key: "senior", label: "50+" },
    { key: "free", label: "Free", flag: true }
  ]
};

window.ER = ER;