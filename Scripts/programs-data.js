/*
  EllisRec2026 - program data
  ------------------------------------------------------------------
  Every card on Sports.aspx, Activities.aspx, SpecialEvents.aspx, the
  home page "Open now" row and Calendar.aspx is built from this file.
  To add or update a program, edit the matching entry below - no HTML
  changes are needed.

  Dates use "YYYY-MM-DD". The badge on each card is calculated from
  them automatically:
    opens     - before this date the card shows "Opens ..."
    deadline  - registration deadline ("Closing Soon" in the final 14 days)
    late      - optional late-registration deadline
    end       - last day of the program/event
    next      - shown once everything has passed, e.g. "Spring 2027"
    status    - optional manual override: open | ongoing | session | closed
*/
var ER = window.ER || {};

ER.links = {
  register: "https://www.jarvisregister.com/default.aspx?org=ellisrec",
  programGuide: "https://heyzine.com/flip-book/d5b2df77f2.html",
  backgroundCheck: "https://opportunities.averity.com/EllisRec",
  practiceAvailability: "https://www.ellisrec.org/PracticeAvailability.aspx",
  practiceRequest: "https://www.ellisrec.org/PracticeRequest.aspx",
  facebook: "https://www.facebook.com/ellisrec.org/",
  instagram: "https://www.instagram.com/ellisrecreationcommission/",
  docs: "https://www.jarvisrec.com/documents/Ellis/"
};

ER.doc = function (fileName) {
  return ER.links.docs + encodeURI(fileName);
};

ER.weekly = function (weekday, from, to, base, skip) {
  var out = [];
  var parts = from.split("-");
  var d = new Date(+parts[0], +parts[1] - 1, +parts[2]);
  var endParts = to.split("-");
  var end = new Date(+endParts[0], +endParts[1] - 1, +endParts[2]);
  while (d.getDay() !== weekday) { d.setDate(d.getDate() + 1); }
  while (d <= end) {
    var iso = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2);
    if (!skip || skip.indexOf(iso) === -1) {
      out.push($.extend({ date: iso }, base));
    }
    d.setDate(d.getDate() + 7);
  }
  return out;
};

ER.collections = {
  sports: [
    { key: "basketball", label: "Basketball" },
    { key: "diamond", label: "Baseball & Softball" },
    { key: "soccer", label: "Soccer" },
    { key: "volleyball", label: "Volleyball" },
    { key: "football", label: "Football" }
  ],
  activities: [
    { key: "youth", label: "Youth" },
    { key: "adult", label: "Adult" },
    { key: "fifty", label: "50+" },
    { key: "free", label: "Free" }
  ],
  events: [
    { key: "community", label: "Community" },
    { key: "holiday", label: "Holiday" }
  ]
};

ER.programs = [
  /* ---------------------------------------------------- SPORTS ---- */
  {
    id: "instructional-basketball", collection: "sports", cat: "basketball",
    kicker: "Basketball", title: "1st & 2nd Grade Instructional Basketball",
    img: "images/basketball.jpg", chips: ["Grades 1-2", "Girls & Boys"],
    fee: "$25", deadline: "2026-10-07", end: "2026-11-14", next: "Fall 2027",
    facts: [
      ["Dates", "Saturdays - Oct 24, 31, Nov 7 & 14"],
      ["Time", "Girls 9:00-9:50 am | Boys 10:00-10:50 am"]
    ],
    summary: "A low-pressure introduction to dribbling, passing and shooting, taught in short weekly sessions.",
    calendar: [
      { date: "2026-10-24", title: "Instructional Basketball", time: "9:00 am" },
      { date: "2026-10-31", title: "Instructional Basketball", time: "9:00 am" },
      { date: "2026-11-07", title: "Instructional Basketball", time: "9:00 am" },
      { date: "2026-11-14", title: "Instructional Basketball - final session", time: "9:00 am" }
    ]
  },
  {
    id: "hrc-basketball", collection: "sports", cat: "basketball",
    kicker: "Basketball", title: "3rd-4th Grade HRC Basketball League",
    img: "images/basketball.jpg", imgPos: "30% 50%", chips: ["Grades 3-4", "Girls & Boys"],
    fee: "$40", feeNote: "$48 late", status: "open",
    facts: [
      ["Practice", "Begins in December"],
      ["Games", "Saturdays in January"],
      ["Where", "Hays Recreation Center gyms"]
    ],
    summary: "Ellis teams play in the Hays Recreation Commission league. Girls and boys play on separate teams.",
    links: [{ label: "Registration form (PDF)", url: ER.doc("3rd- 4th grade BB Reg form 2026.pdf") }]
  },
  {
    id: "fifth-basketball", collection: "sports", cat: "basketball",
    kicker: "Basketball", title: "5th Grade Basketball",
    img: "images/basketball.jpg", imgPos: "70% 50%", chips: ["Grade 5", "Girls & Boys teams"],
    fee: "See schedule", status: "session",
    facts: [["Season", "In progress - check team schedules"]],
    summary: "Game schedules for this season's 5th grade girls and boys teams.",
    links: [
      { label: "Boys game schedule (PDF)", url: ER.doc("5th grade boys basketball schedule.pdf") },
      { label: "Girls game schedule (PDF)", url: ER.doc("5th grade girls basketball schedule.pdf") }
    ],
    register: false
  },
  {
    id: "tball", collection: "sports", cat: "diamond",
    kicker: "T-Ball", title: "Coed T-Ball",
    img: "images/49.jpg", imgPos: "50% 35%", chips: ["Ages 4-6", "Coed"],
    fee: "$25", end: "2026-06-30", next: "Spring 2027",
    facts: [["Season", "May - June"], ["Where", "Ellis ball fields"]],
    summary: "First swings, first base hits and lots of high-fives. Coaches keep it fun and simple."
  },
  {
    id: "machine-pitch-baseball", collection: "sports", cat: "diamond",
    kicker: "Baseball", title: "Machine Pitch Baseball",
    img: "images/5.jpg", chips: ["Entering grades 2-5", "In-town league"],
    fee: "$35", feeNote: "includes T-shirt",
    deadline: "2026-04-01", late: "2026-04-08", end: "2026-06-30", next: "Spring 2027",
    facts: [["Deadline", "Apr 1 (late Apr 8)"], ["Where", "Ellis ball fields"]],
    summary: "An in-town league that teaches fundamentals with a pitching machine so every at-bat counts."
  },
  {
    id: "wk-baseball", collection: "sports", cat: "diamond",
    kicker: "Baseball", title: "Western Kansas Baseball",
    img: "images/strike-zone.jpg", chips: ["Entering grades 5-7", "Travel"],
    fee: "$30", feeNote: "w/ jersey | $50 needs jersey",
    deadline: "2026-04-01", late: "2026-04-08", end: "2026-07-15", next: "Spring 2027",
    facts: [["Deadline", "Apr 1 (late Apr 8: $38 / $58)"], ["Games", "Travel around Western Kansas"]],
    summary: "Competitive baseball for older players. Teams travel to games across the region."
  },
  {
    id: "machine-pitch-softball", collection: "sports", cat: "diamond",
    kicker: "Softball", title: "Machine Pitch Softball",
    img: "images/1.jpg", chips: ["Entering grades 2-5", "Girls"],
    fee: "$30", feeNote: "$35 late, includes T-shirt",
    deadline: "2026-04-01", late: "2026-04-08", end: "2026-06-30", next: "Spring 2027",
    facts: [["Deadline", "Apr 1 (late Apr 8)"], ["Where", "Ellis ball fields"]],
    summary: "Girls build softball skills against a pitching machine in a supportive in-town league."
  },
  {
    id: "wk-softball", collection: "sports", cat: "diamond",
    kicker: "Softball", title: "Western Kansas Softball",
    img: "images/34.jpg", imgPos: "50% 40%", chips: ["Entering grades 5-8", "Travel"],
    fee: "$30", feeNote: "w/ jersey | $50 needs jersey",
    deadline: "2026-04-01", late: "2026-04-08", end: "2026-07-15", next: "Spring 2027",
    facts: [["Deadline", "Apr 1 (late Apr 8: $38 / $58)"], ["Games", "Travel around Western Kansas"]],
    summary: "Competitive fastpitch for older girls with games across Western Kansas."
  },
  {
    id: "little-kickers", collection: "sports", cat: "soccer",
    kicker: "Soccer", title: "Little Kickers",
    img: "images/soccer.jpg", imgPos: "50% 60%", chips: ["Age 4", "Max 15 kids"],
    fee: "$25", deadline: "2027-01-13", end: "2027-02-28", next: "Winter 2028",
    facts: [
      ["Dates", "Sundays - Feb 7, 14, 21 & 28, 2027"],
      ["Time", "6:15 pm"],
      ["Where", "North Campus Gym"]
    ],
    summary: "Indoor soccer games and drills for four-year-olds. Space is limited to 15 players.",
    links: [{ label: "Registration form (PDF)", url: ER.doc("Little Kickers Registration 2026.pdf") }],
    calendar: [
      { date: "2027-02-07", title: "Little Kickers", time: "6:15 pm", where: "North Campus Gym" },
      { date: "2027-02-14", title: "Little Kickers", time: "6:15 pm", where: "North Campus Gym" },
      { date: "2027-02-21", title: "Little Kickers", time: "6:15 pm", where: "North Campus Gym" },
      { date: "2027-02-28", title: "Little Kickers", time: "6:15 pm", where: "North Campus Gym" }
    ]
  },
  {
    id: "spring-soccer", collection: "sports", cat: "soccer",
    kicker: "Soccer", title: "U6 & U8 Spring Soccer",
    img: "images/soccer.jpg", chips: ["Ages 5-6 & 7-8", "Coed"],
    fee: "$30", feeNote: "$38 late, includes T-shirt",
    deadline: "2026-02-11", late: "2026-02-18", end: "2026-05-15", next: "Spring 2027",
    facts: [["Deadline", "Feb 11 (late Feb 18)"], ["Age cutoff", "Age as of March 1"]],
    summary: "Small-sided games for young players in two age divisions."
  },
  {
    id: "hrc-soccer", collection: "sports", cat: "soccer",
    kicker: "Soccer", title: "HRC Soccer League (Ages 9-14)",
    img: "images/soccer.jpg", imgPos: "20% 50%", chips: ["Ages 9-14", "HRC league"],
    fee: "$30", feeNote: "w/ jersey | $55 needs jersey",
    deadline: "2026-02-11", late: "2026-02-18", end: "2026-05-15", next: "Spring 2027",
    facts: [["Deadline", "Feb 11 (late: $38 / $63)"], ["Coaches meeting", "Tue, Feb 24 at 7 pm - HRC"]],
    summary: "Ellis teams compete in the Hays Recreation Commission spring soccer league."
  },
  {
    id: "vb-45", collection: "sports", cat: "volleyball",
    kicker: "Volleyball", title: "4th & 5th Grade Volleyball",
    img: "images/vb-camp.jpg", chips: ["Grades 4-5", "Girls"],
    fee: "$40", feeNote: "$45 late",
    deadline: "2026-08-05", late: "2026-08-12", end: "2026-10-31", next: "Fall 2027",
    facts: [["Deadline", "Aug 5 (late Aug 12)"], ["Games", "Saturdays"], ["Bring", "Kneepads"]],
    summary: "A fall league with weekly practices and Saturday games."
  },
  {
    id: "vb-clinic", collection: "sports", cat: "volleyball",
    kicker: "Volleyball", title: "Youth Volleyball Clinic",
    img: "images/vb-camp.jpg", imgPos: "50% 70%", chips: ["Elementary", "3 sessions"],
    fee: "See registration", end: "2026-10-04", next: "Fall 2027",
    facts: [
      ["Dates", "Sundays - Sept 20, 27 & Oct 4"],
      ["Time", "6:00-7:00 pm"],
      ["Where", "Washington Grade School gym"]
    ],
    summary: "Skill sessions on passing, setting and serving for younger players."
  },
  {
    id: "flag-football", collection: "sports", cat: "football",
    kicker: "Flag Football", title: "HRC Flag Football",
    img: "images/flag-football.jpg", chips: ["Boys & Girls divisions", "Ages 6-12"],
    fee: "See registration", end: "2026-10-31", next: "Fall 2027",
    facts: [
      ["Practices", "Begin week of Aug 24"],
      ["Games", "Sundays, starting Sept 13"],
      ["Age cutoff", "Age as of Sept 1"]
    ],
    summary: "Non-contact football in the Hays Recreation Commission league, with separate boys and girls divisions."
  },
  {
    id: "tackle-football", collection: "sports", cat: "football",
    kicker: "Tackle Football", title: "Solomon Valley Jr. Tackle Football",
    img: "images/football.jpg", chips: ["Youth", "Equipment provided"],
    fee: "See registration", feeNote: "+ $100 refundable equipment deposit",
    end: "2026-10-31", next: "Fall 2027",
    facts: [
      ["Equipment", "Check-out Aug 10-11"],
      ["Parent meeting", "Fri, Aug 14 at 6 pm - ERC office"],
      ["Required", "Physical & concussion forms"]
    ],
    summary: "Played through the Solomon Valley Jr. Football Association. Players must have a current physical and signed concussion form.",
    links: [
      { label: "KSHSAA physical form (PDF)", url: ER.doc("FORM-PPE.pdf") },
      { label: "Concussion release (PDF)", url: ER.doc("Parent-Student Signoff.pdf") }
    ]
  },

  /* ------------------------------------------------ ACTIVITIES ---- */
  {
    id: "holiday-craft", collection: "activities", cat: "youth",
    kicker: "Youth Activity", title: "Holiday Craft Class",
    img: "images/crafts.jpg", chips: ["PreK & up", "Max 12 kids"],
    fee: "See registration", deadline: "2026-12-02", end: "2026-12-16",
    facts: [
      ["Dates", "Dec 15 or Dec 16"],
      ["Time", "3:45 pm"],
      ["Where", "Ellis Rec Activity Room"]
    ],
    summary: "Make-and-take holiday crafts. PreK children need an adult with them.",
    calendar: [
      { date: "2026-12-15", title: "Holiday Craft Class", time: "3:45 pm", where: "Ellis Rec Activity Room" },
      { date: "2026-12-16", title: "Holiday Craft Class", time: "3:45 pm", where: "Ellis Rec Activity Room" }
    ]
  },
  {
    id: "walk-with-ease", collection: "activities", cat: "adult",
    kicker: "Adult Fitness", title: "Walk With Ease",
    img: "images/walking.jpg", chips: ["Adults", "6 weeks"],
    fee: "Free", deadline: "2026-04-22", end: "2026-06-25", next: "Spring 2027",
    facts: [
      ["Dates", "Tue & Thu - May 5 to June 25"],
      ["Time", "9:30-10:30 am"],
      ["Where", "North Campus Gym"]
    ],
    summary: "The Arthritis Foundation's walking program: warm-up, a group walk and stretching, at your own pace."
  },
  {
    id: "hundred-mile", collection: "activities", cat: "adult",
    kicker: "Adult Fitness", title: "100-Mile Challenge",
    chips: ["Adults", "Self-paced"],
    fee: "Free", feeNote: "free shirt for finishers", end: "2026-05-18", next: "Spring 2027",
    facts: [["Dates", "April 1 - May 18"], ["How", "Walk, run or bike - log your miles"]],
    summary: "Log 100 miles in seven weeks any way you like and earn a free shirt."
  },
  {
    id: "pinochle", collection: "activities", cat: "fifty",
    kicker: "50+ Activity", title: "Pinochle",
    img: "images/seniors.jpg", chips: ["Ages 50+", "Weekly"],
    fee: "Free", status: "ongoing", register: false,
    facts: [
      ["When", "Wednesdays, 1:00-3:00 pm"],
      ["Where", "ERC Office, 1204 Washington"]
    ],
    summary: "Drop in for an afternoon of cards. No registration needed.",
    calendar: ER.weekly(3, "2026-11-01", "2027-05-31",
      { title: "Pinochle", time: "1:00 pm", where: "ERC Office" },
      ["2026-11-04"]).concat([
      { date: "2026-11-04", title: "Pinochle", time: "1:00 pm", where: "Good Samaritan" }
    ])
  },
  {
    id: "bingo", collection: "activities", cat: "fifty",
    kicker: "50+ Activity", title: "Senior Bingo",
    img: "images/seniors.jpg", imgPos: "70% 50%", chips: ["Ages 50+", "Monthly"],
    fee: "Free", end: "2026-10-21", next: "January 2027", register: false,
    facts: [
      ["When", "3rd Wednesday of the month"],
      ["Off months", "No bingo in April, November or December"]
    ],
    summary: "A monthly bingo afternoon with friends and prizes.",
    calendar: [
      { date: "2026-01-21", title: "Senior Bingo" }, { date: "2026-02-18", title: "Senior Bingo" },
      { date: "2026-03-18", title: "Senior Bingo" }, { date: "2026-05-20", title: "Senior Bingo" },
      { date: "2026-06-17", title: "Senior Bingo" }, { date: "2026-07-15", title: "Senior Bingo" },
      { date: "2026-08-19", title: "Senior Bingo" }, { date: "2026-09-16", title: "Senior Bingo" },
      { date: "2026-10-21", title: "Senior Bingo" }
    ]
  },
  {
    id: "gather-connect", collection: "activities", cat: "fifty",
    kicker: "50+ Activity", title: "Gather & Connect",
    chips: ["Ages 50+", "Monthly"],
    fee: "See registration", status: "ongoing",
    facts: [["Last gathering", "Nov 5, 12:00 pm - Ellis Golf Club"], ["Next", "Watch Facebook for the date"]],
    summary: "A monthly lunch get-together to meet neighbors and catch up.",
    calendar: [{ date: "2026-11-05", title: "Gather & Connect", time: "12:00 pm", where: "Ellis Golf Club" }]
  },
  {
    id: "bracket", collection: "activities", cat: "free",
    kicker: "Free Activity", title: "NCAA Bracket Challenge",
    chips: ["Youth & Adult divisions"],
    fee: "Free", end: "2026-04-06", next: "March 2027", register: false,
    facts: [["Where", "Online at poolhost.com - Pool ID 80061"], ["Sponsor", "Arthur's Pizza"]],
    summary: "Fill out a March Madness bracket and compete against your neighbors for prizes. Call the office for the pool password."
  },

  /* ------------------------------------------- SPECIAL EVENTS ---- */
  {
    id: "thanksgiving", collection: "events", cat: "community", kind: "event",
    kicker: "Community Event", title: "Thanksgiving Dinner",
    img: "images/thanksgiving.jpg", chips: ["Ages 50+", "First 75 RSVPs"],
    fee: "3 non-perishable items", deadline: "2026-11-04", end: "2026-11-18",
    facts: [
      ["Date", "Wed, Nov 18, 2026"],
      ["Time", "Doors 11:30 am | Dinner 12:00 pm"],
      ["Where", "Knights of Columbus Hall"]
    ],
    summary: "A free holiday meal for our 50+ community. Admission is three non-perishable food items for the local pantry.",
    calendar: [{ date: "2026-11-18", title: "Thanksgiving Dinner", time: "12:00 pm", where: "Knights of Columbus Hall" }]
  },
  {
    id: "polar-express", collection: "events", cat: "holiday", kind: "event",
    kicker: "Holiday Event", title: "Polar Express",
    img: "images/polar-express.jpg", chips: ["All ages", "Pajamas welcome"],
    fee: "$5", feeNote: "suggested donation per passenger", end: "2026-12-06", register: false,
    facts: [
      ["Dates", "Dec 4 & 6: 6-8 pm | Dec 5: 6-9 pm"],
      ["Where", "Ellis Railroad Museum Depot"],
      ["Hosted by", "Polar Express Committee"]
    ],
    summary: "Climb aboard at the depot for a holiday ride, hot cocoa and a visit with Santa.",
    calendar: [
      { date: "2026-12-04", title: "Polar Express", time: "6:00 pm", where: "Ellis Railroad Museum Depot" },
      { date: "2026-12-05", title: "Polar Express", time: "6:00 pm", where: "Ellis Railroad Museum Depot" },
      { date: "2026-12-06", title: "Polar Express", time: "6:00 pm", where: "Ellis Railroad Museum Depot" }
    ]
  },
  {
    id: "gingerbread", collection: "events", cat: "holiday", kind: "event",
    kicker: "Holiday Event", title: "Gingerbread House Contest", img: "images/gingerbread.jpg",
    chips: ["Families"], fee: "See form", status: "open", end: "2026-12-31",
    facts: [["How to enter", "Return the registration form to the Rec office"]],
    summary: "Build, decorate and show off your best gingerbread creation.",
    links: [{ label: "Registration form (PDF)", url: ER.doc("Gingerbread House Registration 2026.pdf") }],
    register: false
  },
  {
    id: "decorating", collection: "events", cat: "holiday", kind: "event",
    kicker: "Holiday Event", title: "Christmas Decorating Contest", img: "images/decorating.jpg",
    chips: ["Homes & businesses"], fee: "See form", status: "open", end: "2026-12-31",
    facts: [["How to enter", "Return the registration form to the Rec office"]],
    summary: "Light up Ellis. Register your home or business to be judged.",
    links: [{ label: "Registration form (PDF)", url: ER.doc("Christmas Decorating Contest Registration.pdf") }],
    register: false
  },
  {
    id: "santa-letter", collection: "events", cat: "holiday", kind: "event",
    kicker: "Holiday Event", title: "Letter From Santa", img: "images/santa-letter.jpg",
    chips: ["Kids"], fee: "See form", status: "open", end: "2026-12-24",
    facts: [["How to sign up", "Return the form to the Rec office"]],
    summary: "Your child receives a personalized letter straight from the North Pole.",
    links: [{ label: "Sign-up form (PDF)", url: ER.doc("Letter from Santa registration 26.pdf") }],
    register: false
  }
];

ER.forms = [
  {
    group: "Required for Sports",
    items: [
      { title: "KSHSAA Physical Form", file: "FORM-PPE.pdf", note: "Required for tackle football and some HRC leagues" },
      { title: "Concussion Release Form", file: "Parent-Student Signoff.pdf", note: "Parent & player sign-off" },
      { title: "HRC Code of Ethics - Players and Parents", file: "HRC Code of Ethics- Players and Parents.pdf" },
      { title: "Sportsmanship Code of Ethics", file: "Sportsmanship Code of Ethics 2023.pdf" }
    ]
  },
  {
    group: "Program Registration",
    items: [
      { title: "3rd-4th Grade HRC Basketball League 2026", file: "3rd- 4th grade BB Reg form 2026.pdf" },
      { title: "Little Kickers 2027", file: "Little Kickers Registration 2026.pdf" },
      { title: "Gingerbread House 2026", file: "Gingerbread House Registration 2026.pdf" },
      { title: "Christmas Decorating Contest 2026", file: "Christmas Decorating Contest Registration.pdf" },
      { title: "Letter From Santa 2026", file: "Letter from Santa registration 26.pdf" }
    ]
  },
  {
    group: "Schedules",
    items: [
      { title: "5th Grade Boys Basketball Game Schedule", file: "5th grade boys basketball schedule.pdf" },
      { title: "5th Grade Girls Basketball Game Schedule", file: "5th grade girls basketball schedule.pdf" }
    ]
  },
  {
    group: "Coaches, Jobs & Facilities",
    items: [
      { title: "National Standards for Youth Sports", file: "National_Standards_for_Youth_Sports_2017.pdf" },
      { title: "Application for Paid Coaching Position", file: "Paid Coaching application.pdf" },
      { title: "Application - Referee / Umpire / Scorekeeper", file: "Referee-Umpire-Scorekeep Application.pdf" },
      { title: "Application for Employment", file: "Application.pdf" },
      { title: "Board Member Application", file: "BoardMemberApplication.pdf" },
      { title: "Facilities Request Form", file: "Facilities Request Form.pdf", note: "New" }
    ]
  }
];

window.ER = ER;
