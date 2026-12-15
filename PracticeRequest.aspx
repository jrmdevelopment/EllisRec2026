<%@ Page Title="Practice Request | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Globalization" %>
<%@ Import Namespace="System.Net.Mail" %>

<script runat="server">
    // Coaches request a practice time: season -> league -> team, plus a facility set up for that sport.
    // Same rules and Jarvis procedures as the previous website's PracticeRequest.aspx. A request is refused when
    // it overlaps another reservation or a game, or falls outside the facility's available hours. Otherwise it is
    // saved to FacilityReservation (web_addpractice, EnteredBy "Online User", with prep / cleanup time from the
    // facility's rates) and the office is emailed. Email needs the "SendGridApiKey" appSetting (see Web.config).

    // Activity categories whose active seasons are offered (same list as the previous website).
    // CoEd Softball (487) is adult; the others are youth.
    const string SeasonSql = @"
        SELECT SeasonKey, ProgramName
        FROM dbo.Season
        WHERE OrganizationKey = @OrganizationKey
          AND SeasonStatus = 'A'
          AND ((ActivityCategoryKey IN (476, 485, 486, 489, 490, 514, 515, 556, 945, 946, 947, 948, 949, 950)
                AND ProgramType IN ('Youth', 'Both'))
            OR (ActivityCategoryKey = 487 AND ProgramType IN ('Adult', 'Both')))
        ORDER BY ProgramName";

    // One request at a time per facility, so two coaches can't be given the same slot.
    const string LockSql = @"
        DECLARE @result int;
        EXEC @result = sp_getapplock @Resource = @Name, @LockMode = 'Exclusive', @LockTimeout = 10000;
        IF @result < 0 RAISERROR('Could not lock the facility.', 16, 1);";

    const string RequestTo = "ellisrecoffice@gbta.net";
    const string ReplyTo = "ellisrec@gbta.net";

    static int OrgKey { get { return int.Parse(ConfigurationManager.AppSettings["Organization"]); } }

    // The office's date; the server may be in another time zone.
    static DateTime CentralToday
    {
        get { return TimeZoneInfo.ConvertTimeBySystemTimeZoneId(DateTime.UtcNow, "Central Standard Time").Date; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        PracticeDate.Attributes["min"] = CentralToday.ToString("yyyy-MM-dd");
        ShowMessage("", false);
        if (IsPostBack) { return; }

        // 8:00 am to 10:00 pm, every 15 minutes
        foreach (var list in new[] { StartTime, EndTime })
        {
            list.Items.Add(new ListItem("Choose a time", ""));
            for (var t = new TimeSpan(8, 0, 0); t <= new TimeSpan(22, 0, 0); t += TimeSpan.FromMinutes(15))
            {
                list.Items.Add(new ListItem(Clock(DateTime.Today.Add(t)), t.ToString(@"hh\:mm")));
            }
        }

        ClearChoices();
        TryLoad(delegate(SqlConnection conn)
        {
            var seasons = Run(conn, null, CommandType.Text, SeasonSql, P("@OrganizationKey", OrgKey));
            Fill(Season, seasons, "ProgramName", "SeasonKey", "Choose a season");
            if (seasons.Rows.Count == 0)
            {
                RequestForm.Visible = false;
                ShowMessage("There are no active seasons to request practices for right now.", true);
            }
        });
    }

    // The lists fill when "Show leagues" / "Show teams" is pressed, not on change, so the page never reloads
    // while a keyboard user is still choosing. The changed events run on any postback, so submitting after
    // changing the season or league without pressing the button clears the old choices and asks again.
    void ClearChoices()
    {
        Fill(League, null, "", "", "Choose a season first");
        Fill(Team, null, "", "", "Choose a league first");
        Fill(Facility, null, "", "", "Choose a season first");
    }

    protected void Season_Changed(object sender, EventArgs e)
    {
        ClearChoices();
        if (Season.SelectedValue.Length == 0) { return; }
        TryLoad(delegate(SqlConnection conn)
        {
            var seasonKey = int.Parse(Season.SelectedValue);
            var category = Proc(conn, null, "dbo.web_activitycategorybyseason", P("@SeasonKey", seasonKey)).Rows[0];
            Fill(League, Proc(conn, null, "dbo.web_leaguebyseasonfordd", P("@SeasonKey", seasonKey), P("@LeagueStatus", "A")),
                "LeagueName", "LeagueKey", "Choose a league");
            var facilities = Proc(conn, null, "dbo.web_practicefacilityonweb",
                P("@OrganizationKey", OrgKey), P("@ActivityCategoryKey", category["ActivityCategoryKey"]));
            Fill(Facility, facilities, "FacilityName", "FacilitySpaceKey",
                facilities.Rows.Count > 0 ? "Choose a facility" : "No facilities available online");
            if (League.Enabled) { League.Focus(); }
        });
    }

    protected void League_Changed(object sender, EventArgs e)
    {
        Fill(Team, null, "", "", "Choose a league first");
        if (League.SelectedValue.Length == 0) { return; }
        TryLoad(delegate(SqlConnection conn)
        {
            Fill(Team, Proc(conn, null, "dbo.web_teambyleague", P("@LeagueKey", int.Parse(League.SelectedValue))),
                "TeamName", "TeamKey", "Choose a team");
            if (Team.Enabled) { Team.Focus(); }
        });
    }

    protected void Submit_Click(object sender, EventArgs e)
    {
        // Event validation only accepts dropdown values this page offered, so the keys can be trusted.
        if (Season.SelectedValue.Length == 0 || League.SelectedValue.Length == 0
            || Team.SelectedValue.Length == 0 || Facility.SelectedValue.Length == 0)
        {
            ShowMessage("Choose a season, league, team and facility.", true);
            return;
        }
        DateTime date;
        if (!DateTime.TryParseExact(PracticeDate.Text, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out date)
            || StartTime.SelectedValue.Length == 0 || EndTime.SelectedValue.Length == 0)
        {
            ShowMessage("Enter the practice date, start time and end time.", true);
            return;
        }
        if (date < CentralToday)
        {
            ShowMessage("The practice date can't be in the past.", true);
            return;
        }
        var start = date.Add(TimeSpan.Parse(StartTime.SelectedValue, CultureInfo.InvariantCulture));
        var end = date.Add(TimeSpan.Parse(EndTime.SelectedValue, CultureInfo.InvariantCulture));
        if (start >= end)
        {
            ShowMessage("The start time must be before the end time.", true);
            return;
        }

        string problem;
        try
        {
            problem = SaveRequest(int.Parse(Facility.SelectedValue), int.Parse(Team.SelectedValue), start, end);
        }
        catch (Exception ex)
        {
            Trace.Warn("PracticeRequest", "Could not save the request", ex);
            ShowMessage("Your request could not be submitted. Please try again, or call the office at 785.726.3718.", true);
            return;
        }
        if (problem != null)
        {
            ShowMessage(problem, true);
            return;
        }

        var emailed = SendRequestEmail(start, end);
        ShowMessage("Your request for " + Facility.SelectedItem.Text + " on " + start.ToString("dddd, MMMM d")
            + " from " + Clock(start) + " to " + Clock(end) + " has been submitted. "
            + "It isn't approved until you receive an email confirmation from the office."
            + (emailed ? "" : " We couldn't notify the office automatically, so please call 785.726.3718 to let them know."), false);

        // Keep the team and facility so another time can be requested.
        PracticeDate.Text = "";
        StartTime.SelectedIndex = 0;
        EndTime.SelectedIndex = 0;
    }

    // Returns null when saved, otherwise the reason the time can't be requested.
    string SaveRequest(int facilityKey, int teamKey, DateTime start, DateTime end)
    {
        using (var conn = new SqlConnection(ConfigurationManager.ConnectionStrings["EllisRec"].ConnectionString))
        {
            conn.Open();
            using (var tx = conn.BeginTransaction())
            {
                Run(conn, tx, CommandType.Text, LockSql, P("@Name", "EllisPracticeRequest-" + facilityKey));

                var problem = FindConflict(conn, tx, facilityKey, start, end);
                if (problem != null) { return problem; }   // disposing the transaction rolls it back

                InsertRequest(conn, tx, facilityKey, teamKey, start, end);
                tx.Commit();
                return null;
            }
        }
    }

    void InsertRequest(SqlConnection conn, SqlTransaction tx, int facilityKey, int teamKey, DateTime start, DateTime end)
    {
        var category = Proc(conn, tx, "dbo.web_activitycategorybyseason", P("@SeasonKey", int.Parse(Season.SelectedValue))).Rows[0];
        var applicant = "";
        foreach (DataRow r in Proc(conn, tx, "dbo.web_getheadcoach", P("@TeamKey", teamKey), P("@ProgramType", "Individual")).Rows)
        {
            applicant = Text(r["CoachName"]);
        }
        if (applicant.Length == 0) { applicant = Team.SelectedItem.Text; }

        var groupId = Convert.ToInt32(Proc(conn, tx, "dbo.web_maxgroupid", P("@OrganizationKey", OrgKey)).Rows[0]["GroupId"]);
        var key = Add(conn, tx, "dbo.web_addpractice",
            P("@OrganizationKey", OrgKey),
            P("@FacilitySpaceKey", facilityKey),
            P("@ApplicantName", Left(applicant, 100)),
            P("@StartTimeOfEvent", start),
            P("@EndTimeOfEvent", end),
            P("@PurposeOfUse", Left(Text(category["ActivityCategory"]) + " practice for team " + Team.SelectedItem.Text, 100)),
            P("@ReservationType", "Practice"),
            P("@EnteredBy", "Online User"),
            P("@TeamKey", teamKey),
            P("@GroupKey", groupId),
            P("@ExemptFromCharge", true));

        var rates = Proc(conn, tx, "dbo.facilityrates_byfacilitykey", P("@OrganizationKey", OrgKey), P("@FacilitySpaceKey", facilityKey));
        if (rates.Rows.Count == 0) { return; }
        var rate = rates.Rows[rates.Rows.Count - 1];
        var prep = Minutes(rate["PrepTimeMinutes"]);
        var cleanup = Minutes(rate["CleanupTimeMinutes"]);
        if (prep > 0) { AddExtraTime(conn, tx, key, facilityKey, "Prep Time", start.AddMinutes(-prep), start); }
        if (cleanup > 0) { AddExtraTime(conn, tx, key, facilityKey, "Cleanup Time", end, end.AddMinutes(cleanup)); }
    }

    static void AddExtraTime(SqlConnection conn, SqlTransaction tx, int reservationKey, int facilityKey, string type, DateTime from, DateTime to)
    {
        Add(conn, tx, "dbo.facilityreservation_addprepcleanuptime",
            P("@OrganizationKey", OrgKey),
            P("@FacilityReservationKey", reservationKey),
            P("@FacilitySpaceKey", facilityKey),
            P("@StartTimeOfEvent", from),
            P("@EndTimeOfEvent", to),
            P("@PurposeOfUse", type),
            P("@ApplicantName", type),
            P("@EnteredBy", "Online User"),
            P("@ReservationType", type));
    }

    static string FindConflict(SqlConnection conn, SqlTransaction tx, int facilityKey, DateTime start, DateTime end)
    {
        var overlaps = Proc(conn, tx, "dbo.web_checkreservationoverlap", P("@OrganizationKey", OrgKey),
            P("@FacilitySpaceKey", facilityKey), P("@StartDate", start), P("@EndDate", end));
        if (overlaps.Rows.Count > 0)
        {
            var from = (DateTime)overlaps.Rows[0]["StartTimeOfEvent"];
            var to = (DateTime)overlaps.Rows[0]["EndTimeOfEvent"];
            return "That time overlaps another reservation on " + from.ToString("MMMM d, yyyy") + " from " + Clock(from) + " to " + Clock(to)
                + ". Please choose another time.";
        }

        var games = Proc(conn, tx, "dbo.web_checkoverlappinggames", P("@GameStartTime", start),
            P("@FacilitySpaceKey", facilityKey), P("@MinutesPerGame", (int)(end - start).TotalMinutes));
        if (games.Rows.Count > 0)
        {
            return "That time overlaps a game on " + ((DateTime)games.Rows[0]["GameStartTime"]).ToString("MMMM d, yyyy") + ". Please choose another time.";
        }

        // Available hours: no row, or every day unchecked, means there are no limits.
        var hours = Proc(conn, tx, "dbo.web_availablehoursbyfacility", P("@FacilitySpaceKey", facilityKey));
        foreach (DataRow r in hours.Rows)
        {
            var anyDay = false;
            foreach (var name in Enum.GetNames(typeof(DayOfWeek))) { anyDay |= IsTrue(r[name]); }
            if (!anyDay) { return null; }
        }
        var day = start.DayOfWeek.ToString();
        foreach (DataRow r in hours.Rows)
        {
            if (!IsTrue(r[day])) { return "This facility isn't available for practices on " + day + "s. Please choose another day."; }
            DateTime open, close;
            if (DateTime.TryParse(Text(r[day + "Start"]), CultureInfo.InvariantCulture, DateTimeStyles.NoCurrentDateDefault, out open)
                && DateTime.TryParse(Text(r[day + "End"]), CultureInfo.InvariantCulture, DateTimeStyles.NoCurrentDateDefault, out close)
                && (start.TimeOfDay < open.TimeOfDay || end.TimeOfDay > close.TimeOfDay))
            {
                return "On " + day + "s this facility can only be reserved from " + Clock(open) + " to " + Clock(close) + ".";
            }
        }
        return null;
    }

    // The request is already saved when this runs, so a mail problem is reported but never undoes it.
    bool SendRequestEmail(DateTime start, DateTime end)
    {
        try
        {
            var apiKey = ConfigurationManager.AppSettings["SendGridApiKey"];
            if (string.IsNullOrWhiteSpace(apiKey)) { throw new InvalidOperationException("SendGridApiKey is not set."); }
            using (var mail = new MailMessage())
            using (var smtp = new SmtpClient("smtp.sendgrid.net", 587))
            {
                mail.From = new MailAddress("info@jarvisrec.com", "ERC");
                mail.To.Add(RequestTo);
                mail.ReplyToList.Add(ReplyTo);
                mail.Subject = "Practice Facility Request";
                mail.IsBodyHtml = true;
                mail.Body = "<p>There has been an online practice request for " + HttpUtility.HtmlEncode(Facility.SelectedItem.Text)
                    + ". Please log into Jarvis for the details.</p><p>"
                    + Line("Season", Season.SelectedItem.Text) + Line("League", League.SelectedItem.Text)
                    + Line("Team", Team.SelectedItem.Text) + Line("Facility", Facility.SelectedItem.Text)
                    + Line("Date", start.ToString("MM/dd/yyyy", CultureInfo.InvariantCulture))
                    + Line("Start Time", Clock(start)) + Line("End Time", Clock(end)) + "</p>";
                mail.Headers.Add("X-SMTPAPI", "{\"category\": \"practicerequest\", \"unique_args\": {\"emailsentlogdetailkey\": \"0\"}}");
                smtp.EnableSsl = true;
                smtp.Timeout = 20000;
                smtp.Credentials = new System.Net.NetworkCredential("apikey", apiKey);
                smtp.Send(mail);
            }
            return true;
        }
        catch (Exception ex)
        {
            Trace.Warn("PracticeRequest", "Could not email the office", ex);
            return false;
        }
    }

    static string Line(string label, string value)
    {
        return label + ": <b>" + HttpUtility.HtmlEncode(value) + "</b><br>";
    }

    // ---- helpers ----
    void ShowMessage(string text, bool isError)
    {
        Message.Visible = text.Length > 0;
        Message.InnerText = text;
        Message.Attributes["class"] = isError ? "form-message form-message--error" : "form-message";
        Message.Attributes["role"] = isError ? "alert" : "status";
    }

    void TryLoad(Action<SqlConnection> load)
    {
        try
        {
            using (var conn = new SqlConnection(ConfigurationManager.ConnectionStrings["EllisRec"].ConnectionString))
            {
                conn.Open();
                load(conn);
            }
        }
        catch (Exception ex)
        {
            Trace.Warn("PracticeRequest", "Could not load the lists", ex);
            ShowMessage("Practice requests can't be loaded right now. Please try again later or call the office at 785.726.3718.", true);
        }
    }

    static void Fill(DropDownList list, DataTable rows, string textField, string valueField, string prompt)
    {
        list.Items.Clear();
        list.ClearSelection();
        list.Items.Add(new ListItem(prompt, ""));
        list.Enabled = rows != null && rows.Rows.Count > 0;
        if (rows == null) { return; }
        foreach (DataRow r in rows.Rows) { list.Items.Add(new ListItem(Text(r[textField]), Convert.ToString(r[valueField]))); }
    }

    static SqlParameter P(string name, object value) { return new SqlParameter(name, value); }

    static DataTable Proc(SqlConnection conn, SqlTransaction tx, string name, params SqlParameter[] parameters)
    {
        return Run(conn, tx, CommandType.StoredProcedure, name, parameters);
    }

    static DataTable Run(SqlConnection conn, SqlTransaction tx, CommandType type, string sql, params SqlParameter[] parameters)
    {
        using (var cmd = new SqlCommand(sql, conn, tx) { CommandType = type })
        using (var da = new SqlDataAdapter(cmd))
        {
            cmd.Parameters.AddRange(parameters);
            var table = new DataTable();
            da.Fill(table);
            return table;
        }
    }

    // Runs one of the "add" procedures and returns its @returnKey.
    static int Add(SqlConnection conn, SqlTransaction tx, string name, params SqlParameter[] parameters)
    {
        using (var cmd = new SqlCommand(name, conn, tx) { CommandType = CommandType.StoredProcedure })
        {
            cmd.Parameters.AddRange(parameters);
            var key = cmd.Parameters.Add("@returnKey", SqlDbType.Int);
            key.Direction = ParameterDirection.Output;
            cmd.ExecuteNonQuery();
            return (int)key.Value;
        }
    }

    static string Clock(DateTime t) { return t.ToString("h:mm tt", CultureInfo.InvariantCulture).ToLowerInvariant(); }
    static string Text(object value) { return Convert.ToString(value).Trim(); }
    static string Left(string s, int max) { return s.Length <= max ? s : s.Substring(0, max); }
    static bool IsTrue(object value) { return value is bool && (bool)value; }
    static int Minutes(object value) { return value == DBNull.Value ? 0 : Convert.ToInt32(value); }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">For coaches</span>
                <h1>Practice Request</h1>
                <p class="page-head-wide">Choose your season, league, team and facility, then the date and time. Send one request for each time you want to practice.</p>
            </div>
            <a class="btn btn-ghost" href="PracticeAvailability.aspx">Check availability</a>
        </div>
    </header>

    <div class="wrap request-layout">
        <p id="Message" runat="server" visible="false"></p>
        <form id="RequestForm" runat="server" class="panel" defaultbutton="SubmitRequest">
            <div class="field-grid">
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="Season">Season</asp:Label>
                    <div class="field-row">
                        <asp:DropDownList ID="Season" runat="server" OnSelectedIndexChanged="Season_Changed" required="required" />
                        <asp:Button ID="ShowLeagues" runat="server" Text="Show leagues" CssClass="btn btn-ghost btn-sm" formnovalidate="formnovalidate" />
                    </div>
                </div>
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="League">League</asp:Label>
                    <div class="field-row">
                        <asp:DropDownList ID="League" runat="server" OnSelectedIndexChanged="League_Changed" required="required" />
                        <asp:Button ID="ShowTeams" runat="server" Text="Show teams" CssClass="btn btn-ghost btn-sm" formnovalidate="formnovalidate" />
                    </div>
                </div>
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="Team">Team</asp:Label>
                    <asp:DropDownList ID="Team" runat="server" required="required" />
                </div>
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="Facility">Facility</asp:Label>
                    <asp:DropDownList ID="Facility" runat="server" required="required" />
                </div>
                <div class="field field--full">
                    <asp:Label runat="server" AssociatedControlID="PracticeDate">Practice date</asp:Label>
                    <asp:TextBox ID="PracticeDate" runat="server" TextMode="Date" required="required" />
                </div>
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="StartTime">Start time</asp:Label>
                    <asp:DropDownList ID="StartTime" runat="server" required="required" />
                </div>
                <div class="field">
                    <asp:Label runat="server" AssociatedControlID="EndTime">End time</asp:Label>
                    <asp:DropDownList ID="EndTime" runat="server" required="required" />
                </div>
            </div>
            <div class="form-actions">
                <asp:Button ID="SubmitRequest" runat="server" Text="Submit request" CssClass="btn btn-primary" OnClick="Submit_Click" />
            </div>
        </form>
    </div>

</asp:Content>
