<%@ Page Title="Practice Availability | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Linq" %>

<script runat="server">
    // What is already scheduled at each field and gym, so coaches can find an open practice time.
    // Same Jarvis procedures as the previous website:
    //   web_rentalsshowonwebsite    - the organization's active facilities marked "show on website"
    //   web_resvapprovedbyfacility  - practices, classes, reservations and upcoming games for one facility
    // The facility is picked with ?facility=<FacilitySpaceKey>; the first one is shown by default.
    // ?facility=all shows every facility in the list, each event labeled with its facility name.
    // Rows are written to the page as JSON and drawn by the calendar in Scripts/site.js.
    protected string EventsJson = "[]";
    protected int SelectedFacility;
    protected bool ShowAll;

    protected void Page_Load(object sender, EventArgs e)
    {
        try
        {
            var orgKey = int.Parse(ConfigurationManager.AppSettings["Organization"]);
            var facilities = Proc("dbo.web_rentalsshowonwebsite", new SqlParameter("@OrganizationKey", orgKey));

            // Only facilities in the list can be shown.
            int requested;
            int.TryParse(Request.QueryString["facility"], out requested);
            foreach (DataRow r in facilities.Rows)
            {
                var key = Convert.ToInt32(r["FacilitySpaceKey"]);
                if (SelectedFacility == 0 || key == requested) { SelectedFacility = key; }
            }
            ShowAll = SelectedFacility != 0 && string.Equals(Request.QueryString["facility"], "all", StringComparison.OrdinalIgnoreCase);
            FacilityOptions.DataSource = facilities;
            FacilityOptions.DataBind();
            NoFacilities.Visible = SelectedFacility == 0;
            Schedule.Visible = SelectedFacility != 0;
            if (SelectedFacility != 0) { LoadSchedule(orgKey, facilities); }
        }
        catch (Exception ex)
        {
            Trace.Warn("PracticeAvailability", "Could not load the schedule", ex);
            Schedule.Visible = false;
            NoFacilities.Visible = false;
            LoadError.Visible = true;
        }
    }

    void LoadSchedule(int orgKey, DataTable facilities)
    {
        var found = new List<KeyValuePair<DateTime, Dictionary<string, object>>>();
        var from = DateTime.Today.AddYears(-1);   // the procedure returns every past reservation
        foreach (DataRow f in facilities.Rows)
        {
            var key = Convert.ToInt32(f["FacilitySpaceKey"]);
            if (!ShowAll && key != SelectedFacility) { continue; }
            var rows = Proc("dbo.web_resvapprovedbyfacility",
                new SqlParameter("@OrganizationKey", orgKey), new SqlParameter("@FacilityKey", key));
            foreach (DataRow r in rows.Rows)
            {
                var start = (DateTime)r["StartTimeOfEvent"];
                if (start < from) { continue; }
                string type, title;
                Describe(r, out type, out title);
                var item = new Dictionary<string, object> {
                    { "date", start.ToString("yyyy-MM-dd") },
                    { "time", TimeRange(start, r["EndTimeOfEvent"]) },
                    { "title", title },
                    { "type", type }
                };
                if (ShowAll) { item["where"] = Text(f["FacilityName"]); }
                found.Add(new KeyValuePair<DateTime, Dictionary<string, object>>(start, item));
            }
        }
        var events = found.OrderBy(x => x.Key).Select(x => x.Value).ToList();
        // JavaScriptSerializer escapes angle brackets and ampersands, so the JSON is safe inside a <script> element.
        EventsJson = new System.Web.Script.Serialization.JavaScriptSerializer { MaxJsonLength = int.MaxValue }.Serialize(events);
    }

    // ApplicantName is the name of the coach or the person who booked, so it is only used for games,
    // where the procedure fills it with the two team names. Private reservations show as "Reserved".
    static void Describe(DataRow r, out string type, out string title)
    {
        var purpose = Text(r["PurposeOfUse"]);
        switch (Text(r["ReservationType"]))
        {
            case "Game Schedule":
                type = "game";
                title = Text(r["ApplicantName"]);
                if (title.Length == 0) { title = "Game"; }
                break;
            case "Practice":
                // Jarvis leaves "practice for team" unfinished when the team details are missing.
                type = "practice";
                title = purpose.Length == 0 || purpose == "practice for team" ? "Practice" : purpose;
                break;
            case "Class":
                type = "class";
                title = purpose.Length == 0 ? "Class" : purpose;
                break;
            case "Blocked":
                type = "reserved";
                title = purpose.Length == 0 ? "Reserved" : purpose;
                break;
            default:
                type = "reserved";
                title = "Reserved";
                break;
        }
    }

    static DataTable Proc(string name, params SqlParameter[] parameters)
    {
        using (var conn = new SqlConnection(ConfigurationManager.ConnectionStrings["EllisRec"].ConnectionString))
        using (var cmd = new SqlCommand(name, conn) { CommandType = CommandType.StoredProcedure })
        using (var da = new SqlDataAdapter(cmd))
        {
            cmd.Parameters.AddRange(parameters);
            var table = new DataTable();
            da.Fill(table);
            return table;
        }
    }

    static string TimeRange(DateTime start, object end)
    {
        var from = start.ToString("h:mm tt").ToLowerInvariant();
        return end is DateTime ? from + " - " + ((DateTime)end).ToString("h:mm tt").ToLowerInvariant() : from;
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
                <span class="eyebrow">For coaches</span>
                <h1>Practice Availability</h1>
                <p class="page-head-wide">Choose a field or gym to see what&apos;s already scheduled. If your time is open, send a practice request.</p>
            </div>
            <a class="btn btn-primary" href="PracticeRequest.aspx">Request a practice</a>
        </div>
    </header>

    <asp:PlaceHolder ID="NoFacilities" runat="server" Visible="false">
        <div class="wrap page-note"><p>No facilities are posted right now. Please call the office at <a href="tel:7857263718">785.726.3718</a>.</p></div>
    </asp:PlaceHolder>
    <asp:PlaceHolder ID="LoadError" runat="server" Visible="false">
        <div class="wrap page-note"><p>The schedule can&apos;t be loaded right now. Please try again later or call <a href="tel:7857263718">785.726.3718</a>.</p></div>
    </asp:PlaceHolder>

    <asp:PlaceHolder ID="Schedule" runat="server">
        <div class="wrap">
            <form class="facility-picker" method="get" action="PracticeAvailability.aspx">
                <div class="field">
                    <label for="facility">Field or gym</label>
                    <select id="facility" name="facility">
                        <option value="all"<%= ShowAll ? " selected=\"selected\"" : "" %>>All Fields and Gyms</option>
                        <asp:Repeater ID="FacilityOptions" runat="server">
                            <ItemTemplate>
                                <option value="<%# Eval("FacilitySpaceKey") %>"<%# !ShowAll && Convert.ToInt32(Eval("FacilitySpaceKey")) == SelectedFacility ? " selected=\"selected\"" : "" %>><%#: Eval("FacilityName") %></option>
                            </ItemTemplate>
                        </asp:Repeater>
                    </select>
                </div>
                <button type="submit" class="btn btn-primary">Show schedule</button>
            </form>
        </div>
        <script type="application/json" id="availability-data"><%= EventsJson %></script>
        <div class="wrap" data-render="calendar" data-source="availability-data" data-types="game,practice,class,reserved" data-peek="time"></div>
    </asp:PlaceHolder>

</asp:Content>
