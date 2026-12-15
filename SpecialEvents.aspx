<%@ Page Title="Special Events | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>

<script runat="server">
    // Special events set up in Jarvis (dbo.SpecialEventConfigure) that are active and have not ended.
    // EventStartDate / EventEndDate are the sign-up window; the event's own date and time are in EventDescription.
    // Do not read dbo.SpecialEvent here - that table holds the people who signed up (names, addresses, phones).
    // HasItems: online registration only offers events with at least one active item, so the Register
    // button is hidden when there are none.
    const string EventSql = @"
        SELECT c.SpecialEventConfigureKey, c.EventName, c.EventDescription, c.EventStartDate, c.EventEndDate, c.ProgramCardPicture,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.SpecialEventItem i
                                 WHERE i.SpecialEventConfigureKey = c.SpecialEventConfigureKey
                                   AND i.EventItemStatus = 'A') THEN 1 ELSE 0 END AS HasItems
        FROM dbo.SpecialEventConfigure c
        WHERE c.OrganizationKey = @OrganizationKey
          AND c.EventStatus = 'A'
          AND CAST(c.EventEndDate AS date) >= CAST(GETDATE() AS date)
        ORDER BY c.EventStartDate, c.EventName";

    protected void Page_Load(object sender, EventArgs e)
    {
        EventList.DataSource = LoadEvents();
        EventList.DataBind();
    }

    // Returns an empty table if the database can't be reached, so the page still renders.
    DataTable LoadEvents()
    {
        var table = new DataTable();
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        int orgKey;
        if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)
            || !int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey)) { return table; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand(EventSql, conn))
            using (var da = new SqlDataAdapter(cmd))
            {
                cmd.Parameters.Add("@OrganizationKey", SqlDbType.Int).Value = orgKey;
                da.Fill(table);
            }
        }
        catch (Exception ex)
        {
            Trace.Warn("SpecialEvents", "Could not load events", ex);
            table.Clear();
        }
        return table;
    }

    static bool NotOpenYet(object start)
    {
        return ((DateTime)start).Date > DateTime.Today;
    }

    protected string BadgeKey(object start, object end)
    {
        if (NotOpenYet(start)) { return "coming"; }
        return (((DateTime)end).Date - DateTime.Today).TotalDays <= 14 ? "closing" : "open";
    }

    protected string BadgeLabel(object start, object end)
    {
        if (NotOpenYet(start)) { return "Opens " + ((DateTime)start).ToString("MMM d, yyyy"); }
        return BadgeKey(start, end) == "closing" ? "Closing Soon" : "Registration Open";
    }

    // Card picture chosen in Jarvis (Configuration > Website > Program Card Pictures).
    // SpecialEventConfigure.ProgramCardPicture is relative to the organization's Jarvis document folder
    // (appSettings "ProgramPictureBaseUrl"). Returns "" when there is no picture.
    protected string PictureUrl(object picture)
    {
        var file = Convert.ToString(picture).Trim();
        var baseUrl = ConfigurationManager.AppSettings["ProgramPictureBaseUrl"];
        return file.Length == 0 || string.IsNullOrEmpty(baseUrl) ? "" : baseUrl.TrimEnd('/') + "/" + file;
    }

    // The picture, or the words "Special Event" when there is none.
    protected string CardMedia(object picture)
    {
        var url = PictureUrl(picture);
        return url.Length > 0
            ? "<img src=\"" + HttpUtility.HtmlAttributeEncode(url) + "\" alt=\"\" loading=\"lazy\" />"
            : "<span class=\"pcard-media-word\" aria-hidden=\"true\">Special Event</span>";
    }

    // Plain text: HTML-encoded, line breaks kept.
    protected string Description(object value)
    {
        return HttpUtility.HtmlEncode(Convert.ToString(value).Replace("\r\n", "\n").Trim()).Replace("\n", "<br />");
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Community &amp; holiday</span>
                <h1>Special Events</h1>
                <p>Dinners, contests and holiday traditions that bring Ellis together.</p>
            </div>
            <a class="btn btn-ghost" href="Calendar.aspx">View calendar</a>
        </div>
    </header>

    <div class="wrap browser-results">
        <asp:ListView ID="EventList" runat="server">
            <LayoutTemplate>
                <div class="card-grid">
                    <asp:PlaceHolder ID="itemPlaceholder" runat="server" />
                </div>
            </LayoutTemplate>
            <ItemTemplate>
                <article class="pcard" id="event-<%# Eval("SpecialEventConfigureKey") %>">
                    <div class="pcard-media<%# PictureUrl(Eval("ProgramCardPicture")).Length > 0 ? "" : " pcard-media--word" %>">
                        <%# CardMedia(Eval("ProgramCardPicture")) %>
                        <span class="badge badge--<%# BadgeKey(Eval("EventStartDate"), Eval("EventEndDate")) %>"><%# BadgeLabel(Eval("EventStartDate"), Eval("EventEndDate")) %></span>
                    </div>
                    <div class="pcard-body">
                        <h2 class="pcard-title"><%#: Eval("EventName") %></h2>
                        <p class="pcard-summary"><%# Description(Eval("EventDescription")) %></p>
                        <dl class="pcard-facts">
                            <div><dt>Sign-up</dt><dd><%#: Eval("EventStartDate", "{0:MMM d, yyyy}") %> - <%#: Eval("EventEndDate", "{0:MMM d, yyyy}") %></dd></div>
                        </dl>
                    </div>
                    <div class="pcard-foot">
                        <asp:PlaceHolder runat="server" Visible='<%# !NotOpenYet(Eval("EventStartDate")) && (int)Eval("HasItems") == 1 %>'>
                            <a class="btn btn-primary btn-sm" href="https://www.jarvisregister.com/specialevents/specialevent.aspx?org=ellisrec" target="_blank" rel="noopener">Register<span class="sr-only"> for <%#: Eval("EventName") %></span></a>
                        </asp:PlaceHolder>
                    </div>
                </article>
            </ItemTemplate>
            <EmptyDataTemplate>
                <p class="muted">No special events are posted right now. Check back soon or follow us on <a href="https://www.facebook.com/ellisrec.org/" target="_blank" rel="noopener">Facebook</a>.</p>
            </EmptyDataTemplate>
        </asp:ListView>
    </div>

</asp:Content>
