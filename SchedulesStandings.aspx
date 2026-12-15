<%@ Page Title="Schedules & Standings | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>

<script runat="server">
    // Game schedules and standings for active sports seasons. Same rules and Jarvis procedures as the
    // previous website:
    //   Season.PostGameSchedule          - a season's schedule shows only when this is on
    //   web_leaguebyseasonfordd          - active leagues in the season
    //   web_teambyleague                 - teams in the league
    //   web_schedulebyteamwithscore      - one team's games
    //   web_showstandings                - League.KeepStandings: show scores and standings for this league?
    //   web_teamstandings                - the standings
    // Picked with ?season=&league=&team=. Anything missing or not in its list falls back to the first choice,
    // so only this organization's posted seasons can be shown. ?season=&view=full lists every game in the season.
    const string SeasonSql = @"
        SELECT s.SeasonKey, s.ProgramName, s.PostGameSchedule
        FROM dbo.Season s
        JOIN dbo.ActivityCategory ac ON ac.ActivityCategoryKey = s.ActivityCategoryKey
        WHERE s.OrganizationKey = @OrganizationKey
          AND s.SeasonStatus = 'A'
          AND ac.ActivityType = 'L'
        ORDER BY s.ProgramName";

    const string FullScheduleSql = @"
        SELECT g.GameStartTime, v.TeamName AS VisitorTeamName, h.TeamName AS HomeTeamName, f.FacilityName,
               l.LeagueName, l.KeepStandings, g.GameStatus, g.VisitingTeamScore, g.HomeTeamScore
        FROM dbo.Schedule g
        LEFT JOIN dbo.League l ON l.LeagueKey = g.LeagueKey
        LEFT JOIN dbo.FacilitySpace f ON f.FacilitySpaceKey = g.FacilitySpaceKey
        LEFT JOIN dbo.Team h ON h.TeamKey = g.HomeTeam
        LEFT JOIN dbo.Team v ON v.TeamKey = g.VisitingTeam
        WHERE g.SeasonKey = @SeasonKey
        ORDER BY g.GameStartTime, l.DisplayOrder, f.FacilityName";

    protected int SeasonKey, LeagueKey, TeamKey;
    protected string SeasonName = "", LeagueName = "", TeamName = "";
    protected bool FullView, ShowScores;

    protected void Page_Load(object sender, EventArgs e)
    {
        try
        {
            LoadPage();
        }
        catch (Exception ex)
        {
            Trace.Warn("SchedulesStandings", "Could not load the schedule", ex);
            Schedule.Visible = false;
            Pending.Visible = false;
            NoSeasons.Visible = false;
            LoadError.Visible = true;
        }
    }

    void LoadPage()
    {
        var orgKey = int.Parse(ConfigurationManager.AppSettings["Organization"]);
        var seasons = Fill(SeasonSql, CommandType.Text, new SqlParameter("@OrganizationKey", orgKey));
        var posted = new DataView(seasons, "PostGameSchedule = true", "ProgramName", DataViewRowState.CurrentRows).ToTable();
        var pending = new DataView(seasons, "PostGameSchedule = false OR PostGameSchedule IS NULL", "ProgramName", DataViewRowState.CurrentRows);

        NoSeasons.Visible = seasons.Rows.Count == 0;
        Pending.Visible = pending.Count > 0;
        PendingList.DataSource = pending;
        PendingList.DataBind();
        Schedule.Visible = posted.Rows.Count > 0;
        if (posted.Rows.Count == 0) { return; }

        SeasonKey = Pick(posted, "SeasonKey", "ProgramName", "season", out SeasonName);
        Bind(SeasonOptions, posted);

        FullView = Request.QueryString["view"] == "full";
        TeamView.Visible = !FullView;
        LeaguePickers.Visible = !FullView;
        FullSchedule.Visible = FullView;
        if (FullView)
        {
            Bind(FullGames, Fill(FullScheduleSql, CommandType.Text, new SqlParameter("@SeasonKey", SeasonKey)));
            return;
        }

        var leagues = Proc("dbo.web_leaguebyseasonfordd", new SqlParameter("@SeasonKey", SeasonKey));
        LeagueKey = Pick(leagues, "LeagueKey", "LeagueName", "league", out LeagueName);
        Bind(LeagueOptions, leagues);

        var teams = LeagueKey == 0 ? new DataTable() : Proc("dbo.web_teambyleague", new SqlParameter("@LeagueKey", LeagueKey));
        TeamKey = Pick(teams, "TeamKey", "TeamName", "team", out TeamName);
        Bind(TeamOptions, teams);

        NoTeams.Visible = TeamKey == 0;
        TeamSchedule.Visible = TeamKey != 0;
        if (TeamKey == 0) { return; }

        var keep = Proc("dbo.web_showstandings", new SqlParameter("@LeagueKey", LeagueKey));
        ShowScores = keep.Rows.Count > 0 && true.Equals(keep.Rows[0][0]);

        Bind(Games, Proc("dbo.web_schedulebyteamwithscore",
            new SqlParameter("@SeasonKey", SeasonKey), new SqlParameter("@TeamKey", TeamKey)));
        Standings.Visible = ShowScores;
        if (ShowScores) { Bind(StandingRows, Proc("dbo.web_teamstandings", new SqlParameter("@LeagueKey", LeagueKey))); }
    }

    // The row asked for in the query string, or the first row. 0 when the table is empty.
    int Pick(DataTable table, string keyColumn, string nameColumn, string parameter, out string name)
    {
        int requested, key = 0;
        name = "";
        int.TryParse(Request.QueryString[parameter], out requested);
        foreach (DataRow r in table.Rows)
        {
            var k = Convert.ToInt32(r[keyColumn]);
            if (key == 0 || k == requested) { key = k; name = Text(r[nameColumn]); }
        }
        return key;
    }

    static void Bind(BaseDataBoundControl list, object data)
    {
        list.DataSource = data;
        list.DataBind();
    }

    static void Bind(Repeater list, object data)
    {
        list.DataSource = data;
        list.DataBind();
    }

    static DataTable Proc(string name, params SqlParameter[] parameters)
    {
        return Fill(name, CommandType.StoredProcedure, parameters);
    }

    static DataTable Fill(string sql, CommandType type, params SqlParameter[] parameters)
    {
        using (var conn = new SqlConnection(ConfigurationManager.ConnectionStrings["EllisRec"].ConnectionString))
        using (var cmd = new SqlCommand(sql, conn) { CommandType = type })
        using (var da = new SqlDataAdapter(cmd))
        {
            cmd.Parameters.AddRange(parameters);
            var table = new DataTable();
            da.Fill(table);
            return table;
        }
    }

    protected static string Text(object value)
    {
        return Convert.ToString(value).Trim();
    }

    protected string Option(object key, object name, int selected)
    {
        var k = Convert.ToInt32(key);
        return "<option value=\"" + k + "\"" + (k == selected ? " selected=\"selected\"" : "") + ">"
            + HttpUtility.HtmlEncode(Text(name)) + "</option>";
    }

    // Changes a family needs to see even when the league does not keep scores.
    static bool IsChange(string status)
    {
        return status == "Cancelled" || status == "Rescheduled";
    }

    // "Won 5-3", "Forfeit - Lost", "Cancelled"... from the selected team's side.
    protected string Result(object wonLoss, object gameStatus)
    {
        var status = Text(gameStatus);
        if (IsChange(status)) { return status; }
        if (!ShowScores || status == "Exclude") { return ""; }
        return Regex.Replace(Text(wonLoss), @"(\d)\s+-", "$1-");   // the procedure pads one-digit scores
    }

    // Full schedule: visitor score first, the same order as the team columns.
    protected string Score(object row)
    {
        var r = ((DataRowView)row).Row;
        var status = Text(r["GameStatus"]);
        if (IsChange(status)) { return status; }
        if (!true.Equals(r["KeepStandings"]) || status == "Exclude") { return ""; }
        if (status == "Forfeit") { return status; }
        return r.IsNull("VisitingTeamScore") || r.IsNull("HomeTeamScore") ? "" : r["VisitingTeamScore"] + "-" + r["HomeTeamScore"];
    }

    // The procedure gives a team with no results 1.000, so show a dash until it has played.
    protected string Percent(object won, object lost, object percent)
    {
        return Convert.ToDecimal(won) + Convert.ToDecimal(lost) == 0 ? "-" : Convert.ToDecimal(percent).ToString("0.000");
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Sports</span>
                <h1>Schedules &amp; Standings</h1>
                <p class="page-head-wide">Pick a program, league and team to see game times, locations and results.</p>
            </div>
            <a class="btn btn-ghost" href="Sports.aspx">Back to Sports</a>
        </div>
    </header>

    <div class="wrap schedule-page">

        <asp:PlaceHolder ID="LoadError" runat="server" Visible="false">
            <p>Schedules can&apos;t be loaded right now. Please try again later or call <a href="tel:7857263718">785.726.3718</a>.</p>
        </asp:PlaceHolder>
        <asp:PlaceHolder ID="NoSeasons" runat="server" Visible="false">
            <p>There are no active sports seasons at this time.</p>
        </asp:PlaceHolder>

        <asp:PlaceHolder ID="Schedule" runat="server" Visible="false">
            <form class="schedule-picker" method="get" action="SchedulesStandings.aspx">
                <div class="field">
                    <label for="season">Program</label>
                    <select id="season" name="season">
                        <asp:Repeater ID="SeasonOptions" runat="server">
                            <ItemTemplate><%# Option(Eval("SeasonKey"), Eval("ProgramName"), SeasonKey) %></ItemTemplate>
                        </asp:Repeater>
                    </select>
                </div>
                <% if (FullView) { %><input type="hidden" name="view" value="full" /><% } %>
                <asp:PlaceHolder ID="LeaguePickers" runat="server">
                    <div class="field">
                        <label for="league">League</label>
                        <select id="league" name="league">
                            <asp:Repeater ID="LeagueOptions" runat="server">
                                <ItemTemplate><%# Option(Eval("LeagueKey"), Eval("LeagueName"), LeagueKey) %></ItemTemplate>
                            </asp:Repeater>
                        </select>
                    </div>
                    <div class="field">
                        <label for="team">Team</label>
                        <select id="team" name="team">
                            <asp:Repeater ID="TeamOptions" runat="server">
                                <ItemTemplate><%# Option(Eval("TeamKey"), Eval("TeamName"), TeamKey) %></ItemTemplate>
                            </asp:Repeater>
                        </select>
                    </div>
                </asp:PlaceHolder>
                <%-- A button, not submit-on-change: the page must not reload while a keyboard user is still choosing. --%>
                <button type="submit" class="btn btn-primary">Show schedule</button>
            </form>

            <asp:PlaceHolder ID="TeamView" runat="server">
                <asp:PlaceHolder ID="NoTeams" runat="server" Visible="false">
                    <p>No teams are set up for this league yet.</p>
                </asp:PlaceHolder>

                <asp:PlaceHolder ID="TeamSchedule" runat="server">
                    <section class="schedule-block" aria-labelledby="schedule-title">
                        <div class="schedule-head">
                            <div>
                                <h2 id="schedule-title"><%: TeamName %> schedule</h2>
                                <p><%: SeasonName %> &middot; <%: LeagueName %></p>
                            </div>
                            <div class="schedule-actions">
                                <button type="button" class="btn btn-dark btn-sm" onclick="window.print()">Print team schedule</button>
                                <a class="btn btn-ghost btn-sm" href="SchedulesStandings.aspx?season=<%= SeasonKey %>&amp;view=full">Full schedule</a>
                            </div>
                        </div>
                        <asp:ListView ID="Games" runat="server">
                            <LayoutTemplate>
                                <div class="table-scroll">
                                    <table class="data-table">
                                        <thead><tr><th scope="col">Date</th><th scope="col">Time</th><th scope="col">Visitor</th><th scope="col">Home</th><th scope="col">Location</th><th scope="col">Result</th></tr></thead>
                                        <tbody><asp:PlaceHolder ID="itemPlaceholder" runat="server" /></tbody>
                                    </table>
                                </div>
                            </LayoutTemplate>
                            <ItemTemplate>
                                <tr>
                                    <td class="nowrap"><%#: Eval("GameStartTime", "{0:ddd, MMM d, yyyy}") %></td>
                                    <td class="nowrap"><%#: Eval("GameStartTime", "{0:h:mm tt}") %></td>
                                    <td><%#: Eval("VisitorTeamName") %></td>
                                    <td><%#: Eval("HomeTeamName") %></td>
                                    <td><%#: Eval("FacilityName") %></td>
                                    <td class="nowrap"><%#: Result(Eval("WonLoss"), Eval("GameStatus")) %></td>
                                </tr>
                            </ItemTemplate>
                            <EmptyDataTemplate><p>No games are scheduled for this team yet.</p></EmptyDataTemplate>
                        </asp:ListView>
                    </section>

                    <asp:PlaceHolder ID="Standings" runat="server">
                        <section class="schedule-block" aria-labelledby="standings-title">
                            <div class="schedule-head">
                                <div>
                                    <h2 id="standings-title">Standings</h2>
                                    <p><%: LeagueName %></p>
                                </div>
                            </div>
                            <div class="table-scroll">
                                <table class="data-table">
                                    <thead><tr><th scope="col">Team</th><th scope="col" class="num">Wins</th><th scope="col" class="num">Losses</th><th scope="col" class="num">Points for</th><th scope="col" class="num">Points against</th><th scope="col" class="num">Pct</th></tr></thead>
                                    <tbody>
                                        <asp:Repeater ID="StandingRows" runat="server">
                                            <ItemTemplate>
                                                <tr<%# Convert.ToInt32(Eval("TeamKey")) == TeamKey ? " class=\"is-team\"" : "" %>>
                                                    <td><%#: Eval("TeamName") %></td>
                                                    <td class="num"><%#: Eval("NbrWon", "{0:0.#}") %></td>
                                                    <td class="num"><%#: Eval("NbrLost", "{0:0.#}") %></td>
                                                    <td class="num"><%#: Eval("PointsFor") %></td>
                                                    <td class="num"><%#: Eval("PointsAgainst") %></td>
                                                    <td class="num"><%#: Percent(Eval("NbrWon"), Eval("NbrLost"), Eval("WLPercent")) %></td>
                                                </tr>
                                            </ItemTemplate>
                                        </asp:Repeater>
                                    </tbody>
                                </table>
                            </div>
                        </section>
                    </asp:PlaceHolder>
                </asp:PlaceHolder>
            </asp:PlaceHolder>

            <asp:PlaceHolder ID="FullSchedule" runat="server" Visible="false">
                <section class="schedule-block" aria-labelledby="full-title">
                    <div class="schedule-head">
                        <div>
                            <h2 id="full-title">Full schedule</h2>
                            <p><%: SeasonName %></p>
                        </div>
                        <div class="schedule-actions">
                            <button type="button" class="btn btn-dark btn-sm" onclick="window.print()">Print full schedule</button>
                            <a class="btn btn-ghost btn-sm" href="SchedulesStandings.aspx?season=<%= SeasonKey %>">Team schedules</a>
                        </div>
                    </div>
                    <asp:ListView ID="FullGames" runat="server">
                        <LayoutTemplate>
                            <div class="table-scroll">
                                <table class="data-table">
                                    <thead><tr><th scope="col">Date</th><th scope="col">Time</th><th scope="col">League</th><th scope="col">Visitor</th><th scope="col">Home</th><th scope="col">Location</th><th scope="col">Score</th></tr></thead>
                                    <tbody><asp:PlaceHolder ID="itemPlaceholder" runat="server" /></tbody>
                                </table>
                            </div>
                        </LayoutTemplate>
                        <ItemTemplate>
                            <tr>
                                <td class="nowrap"><%#: Eval("GameStartTime", "{0:ddd, MMM d, yyyy}") %></td>
                                <td class="nowrap"><%#: Eval("GameStartTime", "{0:h:mm tt}") %></td>
                                <td><%#: Eval("LeagueName") %></td>
                                <td><%#: Eval("VisitorTeamName") %></td>
                                <td><%#: Eval("HomeTeamName") %></td>
                                <td><%#: Eval("FacilityName") %></td>
                                <td class="nowrap"><%#: Score(Container.DataItem) %></td>
                            </tr>
                        </ItemTemplate>
                        <EmptyDataTemplate><p>No games are scheduled for this program yet.</p></EmptyDataTemplate>
                    </asp:ListView>
                </section>
            </asp:PlaceHolder>
        </asp:PlaceHolder>

        <asp:PlaceHolder ID="Pending" runat="server" Visible="false">
            <section class="schedule-pending" aria-labelledby="pending-title">
                <h2 id="pending-title">Not posted yet</h2>
                <p>The game schedules for these programs aren&apos;t ready. Check back soon or check the <a href="Forms.aspx">&apos;Forms: Schedules&apos;</a> section for printable schedules.</p>
                <ul>
                    <asp:Repeater ID="PendingList" runat="server">
                        <ItemTemplate><li><%#: Eval("ProgramName") %></li></ItemTemplate>
                    </asp:Repeater>
                </ul>
            </section>
        </asp:PlaceHolder>
    </div>

</asp:Content>
