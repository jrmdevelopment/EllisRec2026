<%@ Page Title="Calendar | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>

<script runat="server">
    // Calendar entries come from Jarvis through dbo.web_formastercalendar, the same procedure the previous
    // website used (EllisRec TelerikScheduler.ashx). It returns 12 months back to 12 months ahead of: posted
    // games, practices, class dates, facility reservations, and the ActivityCalendar table (manual entries
    // and "Last day to register"). Rows are written to the page as JSON and drawn by Scripts/site.js.
    protected string EventsJson = "[]";

    protected void Page_Load(object sender, EventArgs e)
    {
        var table = LoadCalendar();
        LoadError.Visible = table == null;
        if (table == null) { return; }

        var events = new List<object>();
        foreach (DataRow r in table.Rows)
        {
            var type = CalendarType(Text(r["AppointmentType"]));
            if (type == null) { continue; }
            var start = (DateTime)r["StartTimeOfEvent"];
            events.Add(new Dictionary<string, object> {
                { "date", start.ToString("yyyy-MM-dd") },
                { "time", type == "deadline" ? "" : TimeRange(start, r["EndTimeOfEvent"]) },
                { "title", EntryTitle(r) },
                { "where", Text(r["FacilityName"]) },
                { "type", type }
            });
        }
        // JavaScriptSerializer escapes angle brackets and ampersands, so the JSON is safe inside a <script> element.
        EventsJson = new System.Web.Script.Serialization.JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Serialize(events);
    }

    // Returns null if the calendar can't be loaded.
    DataTable LoadCalendar()
    {
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        int orgKey;
        if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)
            || !int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey)) { return null; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand("dbo.web_formastercalendar", conn) { CommandType = CommandType.StoredProcedure })
            using (var da = new SqlDataAdapter(cmd))
            {
                cmd.Parameters.Add("@OrganizationKey", SqlDbType.Int).Value = orgKey;
                cmd.Parameters.Add("@FacilitySpaceKey", SqlDbType.Int).Value = 0;   // 0 = all facilities
                var table = new DataTable();
                da.Fill(table);
                return table;
            }
        }
        catch (Exception ex)
        {
            Trace.Warn("Calendar", "Could not load the calendar", ex);
            return null;
        }
    }

    // AppointmentType -> calendar filter. Types not listed are not shown (same list as the previous website).
    static string CalendarType(string appointmentType)
    {
        switch (appointmentType)
        {
            case "Game": return "game";
            case "Practice": return "practice";
            case "Class":
            case "Class Schedule": return "class";
            case "LastDay": return "deadline";
            case "Blocked":
            case "Individual":
            case "Business":
            case "Nonprofit": return "reserved";
            default: return null;
        }
    }

    // FacilitySubject is the title, except on practices and facility reservations, where it holds the name of
    // the coach or the person who booked. Those names are not published; PurposeOfUse is shown instead.
    // The procedure sets ApplicantName to "RESERVED" on facility reservations.
    static string EntryTitle(DataRow r)
    {
        var type = Text(r["AppointmentType"]);
        var purpose = Text(r["PurposeOfUse"]);
        // Jarvis leaves "practice for team" unfinished when the team details are missing.
        if (type == "Practice") { return purpose.Length == 0 || purpose == "practice for team" ? "Practice" : purpose; }
        if (Text(r["ApplicantName"]) == "RESERVED")
        {
            return (type == "Blocked" || type == "Class") && purpose.Length > 0 ? purpose : "Reserved";
        }
        return Text(r["FacilitySubject"]);
    }

    static string TimeRange(DateTime start, object endValue)
    {
        var from = start.ToString("h:mm tt").ToLowerInvariant();
        if (!(endValue is DateTime) || (DateTime)endValue <= start) { return start.TimeOfDay == TimeSpan.Zero ? "" : from; }
        return from + " - " + ((DateTime)endValue).ToString("h:mm tt").ToLowerInvariant();
    }

    static string Text(object value)
    {
        return Convert.ToString(value).Trim();
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Dates &amp; deadlines</span>
                <h1>Calendar</h1>
                <p class="page-head-wide">Games, practices, classes and registration deadlines. Pick a day to see what&apos;s happening.</p>
            </div>
        </div>
    </header>

    <asp:PlaceHolder ID="LoadError" runat="server" Visible="false">
        <div class="wrap"><p class="muted" style="padding-top: 24px">The calendar can&apos;t be loaded right now. Please try again later or call <a href="tel:7857263718">785.726.3718</a>.</p></div>
    </asp:PlaceHolder>

    <script type="application/json" id="calendar-data"><%= EventsJson %></script>
    <div class="wrap" data-render="calendar" data-source="calendar-data"></div>

</asp:Content>
