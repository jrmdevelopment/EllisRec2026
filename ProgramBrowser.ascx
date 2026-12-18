<%@ Control Language="C#" ClassName="ProgramBrowser" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>

<script runat="server">
    // Program browser for Sports.aspx and Activities.aspx.
    // Lists seasons (dbo.Season) currently open for registration whose activity category has the given
    // ActivityCategory.ActivityType ('L' = sports/leagues, 'A' = activities).
    // Sports: ProgramType 'Youth' or 'Both' -> Youth chip, 'Adult' -> Adult chip.
    // Activities (see Category):
    //   50+   - ActivityCategoryKey 483 (any ProgramType)
    //   Adult - ActivityCategoryKey 478 and ProgramType 'Adult'
    //   Youth - ProgramType 'Youth' or 'Both', in any category but 483 and 478
    //           (an 'Adult' program in another category is not listed)
    //   Free - cost starts with "Free", or is blank and every fee is zero (see IsFree). A free program
    //          stays in its Youth, Adult or 50+ group as well.
    // FreeEvents="true" also adds special events (dbo.SpecialEventConfigure) that have a free item; their cards
    // show only under the Free chip, above the programs (see FreeEventSql).
    // Rows are written to the page as JSON and drawn by the program browser in Scripts/site.js.
    //
    // Usage: <uc:ProgramBrowser runat="server" ActivityType="L" Collection="sports" />

    public string ActivityType { get; set; }   // ActivityCategory.ActivityType to show
    public string Collection { get; set; }     // key in ER.collections (Scripts/programs-data.js)
    public bool FreeEvents { get; set; }       // add free special events (Activities page)

    const string SeasonSql = @"
        SELECT s.SeasonKey, s.ProgramName, s.ProgramType, s.ProgramDescription, s.RegistrationEnd,
               s.DateInformation, s.CostInformation, s.AgeRequirementText, s.ProgramLocation, s.ProgramCardPicture,
               ac.ActivityCategory, s.ActivityCategoryKey,
               (SELECT MAX(ISNULL(l.PlayerFee, 0) + ISNULL(l.MemberFee, 0) + ISNULL(l.NonmemberFee, 0) + ISNULL(l.TeamFee, 0))
                FROM dbo.League l WHERE l.SeasonKey = s.SeasonKey) AS HighestFee
        FROM dbo.Season s
        INNER JOIN dbo.ActivityCategory ac ON s.ActivityCategoryKey = ac.ActivityCategoryKey
        WHERE s.OrganizationKey = @OrganizationKey
          AND ac.ActivityType = @ActivityType
          AND s.SeasonStatus = 'A'
          AND s.ProgramType IN ('Youth', 'Both', 'Adult')
          AND s.RegistrationStart <= GETDATE()
          AND CAST(s.RegistrationEnd AS date) >= CAST(GETDATE() AS date)
        ORDER BY s.RegistrationEnd, s.ProgramName";

    // Same events as SpecialEvents.aspx (active, not ended), but only those with an active item that costs $0
    // for members and nonmembers (a blank price counts as $0). Never read dbo.SpecialEvent (sign-ups).
    const string FreeEventSql = @"
        SELECT c.SpecialEventConfigureKey, c.EventName, c.EventDescription, c.EventStartDate, c.EventEndDate, c.ProgramCardPicture
        FROM dbo.SpecialEventConfigure c
        WHERE c.OrganizationKey = @OrganizationKey
          AND c.EventStatus = 'A'
          AND CAST(c.EventEndDate AS date) >= CAST(GETDATE() AS date)
          AND EXISTS (SELECT 1 FROM dbo.SpecialEventItem i
                      WHERE i.SpecialEventConfigureKey = c.SpecialEventConfigureKey
                        AND i.EventItemStatus = 'A'
                        AND ISNULL(i.EventItemPrice, 0) = 0
                        AND ISNULL(i.EventItemPriceNon, 0) = 0)
        ORDER BY c.EventStartDate, c.EventName";

    protected string ProgramsJson = "[]";
    protected string DataId { get { return Collection + "-data"; } }

    protected void Page_Load(object sender, EventArgs e)
    {
        var programs = new List<object>();
        if (FreeEvents)
        {
            foreach (DataRow r in Load(FreeEventSql).Rows)
            {
                var start = (DateTime)r["EventStartDate"];
                var end = (DateTime)r["EventEndDate"];
                programs.Add(new Dictionary<string, object> {
                    { "id", "event-" + r["SpecialEventConfigureKey"] },
                    { "collection", Collection },
                    { "cat", "event" },          // its own group, shown only under the Free chip
                    { "kind", "event" },
                    { "free", true },
                    { "kicker", "Special Event" },
                    { "title", Text(r["EventName"]) },
                    { "summary", Text(r["EventDescription"]) },
                    { "fee", "Free" },
                    { "opens", start.ToString("yyyy-MM-dd") },
                    { "deadline", end.ToString("yyyy-MM-dd") },
                    { "facts", new List<string[]> { new[] { "Sign-up", start.ToString("MMM d, yyyy") + " - " + end.ToString("MMM d, yyyy") } } },
                    { "registerUrl", "https://www.jarvisregister.com/specialevents/specialevent.aspx?org=ellisrec" },
                    { "img", PictureUrl(r["ProgramCardPicture"]) }   // "" = no picture (card shows "Special Event")
                });
            }
        }
        foreach (DataRow r in Load(SeasonSql).Rows)
        {
            var facts = new List<string[]>();
            AddFact(facts, "Dates", r["DateInformation"]);
            AddFact(facts, "Location", r["ProgramLocation"]);
            var ages = Text(r["AgeRequirementText"]);
            var cost = Text(r["CostInformation"]);
            var free = IsFree(cost, r["HighestFee"]);
            var cat = Category(r);
            if (cat == null) { continue; }

            programs.Add(new Dictionary<string, object> {
                { "id", "season-" + r["SeasonKey"] },
                { "collection", Collection },
                { "cat", cat },
                { "free", free },
                { "kicker", Text(r["ActivityCategory"]) },
                { "title", Text(r["ProgramName"]) },
                { "chips", ages.Length > 0 ? new[] { ages } : new string[0] },
                { "summary", Summary(r["ProgramDescription"]) },
                { "fee", free && cost.Length == 0 ? "Free" : cost },
                { "deadline", ((DateTime)r["RegistrationEnd"]).ToString("yyyy-MM-dd") },
                { "facts", facts },
                { "img", PictureUrl(r["ProgramCardPicture"]) }   // "" = no picture (card shows the category word)
            });
        }
        // JavaScriptSerializer escapes angle brackets and ampersands, so the JSON is safe inside a <script> element.
        ProgramsJson = new System.Web.Script.Serialization.JavaScriptSerializer().Serialize(programs);
    }

    // Activities: the 50+ and Adult groups are each exactly one activity category, and programs in
    // those categories never show in any other group.
    const int SeniorCategoryKey = 483;
    const int AdultCategoryKey = 478;

    // The filter group ("youth", "adult" or "senior") for a season, or null to leave it off the page.
    string Category(DataRow r)
    {
        var programType = Text(r["ProgramType"]);
        if (ActivityType != "A") { return programType == "Adult" ? "adult" : "youth"; }   // Sports

        var key = Convert.ToInt32(r["ActivityCategoryKey"]);
        if (key == SeniorCategoryKey) { return "senior"; }   // every program in 483, whatever its ProgramType
        if (key == AdultCategoryKey) { return programType == "Adult" ? "adult" : null; }
        return programType == "Youth" || programType == "Both" ? "youth" : null;   // an Adult program in another category is not listed
    }

    // highestFee is null when the program has no leagues (sessions) set up yet, so its cost is unknown.
    static bool IsFree(string cost, object highestFee)
    {
        if (cost.Length == 0) { return highestFee is decimal && (decimal)highestFee == 0; }
        return Regex.IsMatch(cost, @"^(free\b|no (cost|charge|fee)\b|\$?0(\.00)?$)", RegexOptions.IgnoreCase)
            && !Regex.IsMatch(cost, @"\$\s*[1-9]");   // "Free for members, $5 for others" is not free
    }

    // Returns an empty table if the database can't be reached, so the page still renders.
    DataTable Load(string sql)
    {
        var table = new DataTable();
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        int orgKey;
        if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)
            || !int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey)) { return table; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand(sql, conn))
            using (var da = new SqlDataAdapter(cmd))
            {
                cmd.Parameters.Add("@OrganizationKey", SqlDbType.Int).Value = orgKey;
                cmd.Parameters.Add("@ActivityType", SqlDbType.Char, 1).Value = ActivityType ?? "";
                da.Fill(table);
            }
        }
        catch (Exception ex)
        {
            Trace.Warn("Season", "Could not load " + Collection, ex);
            table.Clear();
        }
        return table;
    }

    // Card picture chosen in Jarvis (Configuration > Website > Program Card Pictures). Season.ProgramCardPicture
    // is relative to the organization's Jarvis document folder (appSettings "ProgramPictureBaseUrl").
    static string PictureUrl(object picture)
    {
        var file = Text(picture);
        var baseUrl = ConfigurationManager.AppSettings["ProgramPictureBaseUrl"];
        return file.Length == 0 || string.IsNullOrEmpty(baseUrl) ? "" : baseUrl.TrimEnd('/') + "/" + file;
    }

    static string Text(object value)
    {
        return Convert.ToString(value).Trim();
    }

    static void AddFact(List<string[]> facts, string label, object value)
    {
        var text = Text(value);
        if (text.Length > 0) { facts.Add(new[] { label, text }); }
    }

    // ProgramDescription is HTML pasted from Word. The card shows it as plain text, shortened to ~220 characters.
    static string Summary(object html)
    {
        var text = Regex.Replace(Text(html), @"<(style|script)[^>]*>.*?</\1>", " ", RegexOptions.Singleline | RegexOptions.IgnoreCase);
        text = Regex.Replace(text, @"<[^>]+>", " ");
        text = Regex.Replace(HttpUtility.HtmlDecode(text), @"\s+", " ").Trim();
        if (text.Length <= 220) { return text; }
        var cut = text.LastIndexOf(' ', 220);
        return text.Substring(0, cut > 150 ? cut : 220).TrimEnd(',', ';', ':', '-', ' ') + "...";
    }
</script>

<script type="application/json" id="<%= DataId %>"><%= ProgramsJson %></script>
<div class="program-browser" data-collection="<%= Collection %>" data-source="<%= DataId %>"></div>
