<%@ Control Language="C#" ClassName="ProgramBrowser" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>

<script runat="server">
    // Program browser for Sports.aspx and Activities.aspx.
    // Lists seasons (dbo.Season) currently open for registration whose activity category has the given
    // ActivityCategory.ActivityType ('L' = sports/leagues, 'A' = activities).
    // ProgramType 'Youth' or 'Both' -> Youth chip, 'Adult' -> Adult chip. Activities also have:
    //   50+  - category "Senior Programs", or an age or name such as "50+" or "55 & Older" (see IsSenior)
    //   Free - cost starts with "Free", or is blank and every fee is zero (see IsFree). A free program
    //          stays in its Youth, Adult or 50+ group as well.
    // Rows are written to the page as JSON and drawn by the program browser in Scripts/site.js.
    //
    // Usage: <uc:ProgramBrowser runat="server" ActivityType="L" Collection="sports" />

    public string ActivityType { get; set; }   // ActivityCategory.ActivityType to show
    public string Collection { get; set; }     // key in ER.collections (Scripts/programs-data.js)

    const string SeasonSql = @"
        SELECT s.SeasonKey, s.ProgramName, s.ProgramType, s.ProgramDescription, s.RegistrationEnd,
               s.DateInformation, s.CostInformation, s.AgeRequirementText, s.ProgramLocation, s.ProgramCardPicture,
               ac.ActivityCategory,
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

    protected string ProgramsJson = "[]";
    protected string DataId { get { return Collection + "-data"; } }

    protected void Page_Load(object sender, EventArgs e)
    {
        var programs = new List<object>();
        foreach (DataRow r in LoadSeasons().Rows)
        {
            var facts = new List<string[]>();
            AddFact(facts, "Dates", r["DateInformation"]);
            AddFact(facts, "Location", r["ProgramLocation"]);
            var ages = Text(r["AgeRequirementText"]);
            var cost = Text(r["CostInformation"]);
            var free = IsFree(cost, r["HighestFee"]);
            var cat = ActivityType == "A" && IsSenior(r) ? "senior"
                : Text(r["ProgramType"]) == "Adult" ? "adult" : "youth";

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

    static bool IsSenior(DataRow r)
    {
        return Text(r["ActivityCategory"]).StartsWith("Senior", StringComparison.OrdinalIgnoreCase)
            || Regex.IsMatch(Text(r["AgeRequirementText"]) + " | " + Text(r["ProgramName"]),
                @"\b[56]\d\s*(\+|(years?|yrs?\.?)?\s*(old)?\s*(&|and|or)\s*(older|over|up)\b)|\bsenior citizens?\b", RegexOptions.IgnoreCase);
    }

    // highestFee is null when the program has no leagues (sessions) set up yet, so its cost is unknown.
    static bool IsFree(string cost, object highestFee)
    {
        if (cost.Length == 0) { return highestFee is decimal && (decimal)highestFee == 0; }
        return Regex.IsMatch(cost, @"^(free\b|no (cost|charge|fee)\b|\$?0(\.00)?$)", RegexOptions.IgnoreCase)
            && !Regex.IsMatch(cost, @"\$\s*[1-9]");   // "Free for members, $5 for others" is not free
    }

    DataTable LoadSeasons()
    {
        var table = new DataTable();
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        int orgKey;
        if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)
            || !int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey)) { return table; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand(SeasonSql, conn))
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
