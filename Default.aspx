<%@ Page Title="Ellis Recreation Commission | Ellis, Kansas" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>

<script runat="server">
    // Important Information panel - rows come from dbo.WebsiteNotices (see Database/WebsiteNotices.sql).
    // Uses the "EllisRec" connection string in Web.config. If it is missing or the database can't be
    // reached, the panel shows its "no notices" message instead of breaking the home page.
    const string NoticeSql = @"
        SELECT TOP (6) Title, Body, LinkUrl, LinkText
        FROM dbo.WebsiteNotices
        WHERE OrganizationKey = @OrganizationKey
          AND IsActive = 1
          AND (StartDate IS NULL OR StartDate <= CAST(GETDATE() AS date))
          AND (EndDate   IS NULL OR EndDate   >= CAST(GETDATE() AS date))
        ORDER BY SortOrder, StartDate DESC, WebsiteNoticesKey DESC";

    // Open for registration - active seasons (dbo.Season) and special events (dbo.SpecialEventConfigure)
    // whose sign-up window includes today. Soonest deadline first. Organization key comes from appSettings
    // "Organization". Do not read dbo.SpecialEvent - that table holds the people who signed up.
    // CanRegister: online registration only offers events with an active item, so the Register button is
    // hidden when there are none (same rule as SpecialEvents.aspx).
    const string OpenSql = @"
        SELECT TOP (8) o.*
        FROM (
            SELECT 'season' AS Kind, s.SeasonKey AS ItemKey, s.ProgramName, s.RegistrationEnd, s.DateInformation,
                   s.CostInformation, s.AgeRequirementText, s.ProgramLocation, s.ProgramCardPicture, ac.ActivityCategory,
                   NULL AS EventDescription, 1 AS CanRegister
            FROM dbo.Season s
            LEFT JOIN dbo.ActivityCategory ac ON s.ActivityCategoryKey = ac.ActivityCategoryKey
            WHERE s.OrganizationKey = @OrganizationKey
              AND s.SeasonStatus = 'A'
              AND s.RegistrationStart <= GETDATE()
              AND CAST(s.RegistrationEnd AS date) >= CAST(GETDATE() AS date)
            UNION ALL
            SELECT 'event', c.SpecialEventConfigureKey, c.EventName, c.EventEndDate, NULL,
                   NULL, NULL, NULL, c.ProgramCardPicture, 'Special Event',
                   c.EventDescription,
                   CASE WHEN EXISTS (SELECT 1 FROM dbo.SpecialEventItem i
                                     WHERE i.SpecialEventConfigureKey = c.SpecialEventConfigureKey
                                       AND i.EventItemStatus = 'A') THEN 1 ELSE 0 END
            FROM dbo.SpecialEventConfigure c
            WHERE c.OrganizationKey = @OrganizationKey
              AND c.EventStatus = 'A'
              AND c.EventStartDate <= GETDATE()
              AND CAST(c.EventEndDate AS date) >= CAST(GETDATE() AS date)
        ) o
        ORDER BY o.RegistrationEnd, o.ProgramName";

    // Coming up - active seasons and special events whose sign-up has not opened yet (start date in the
    // future). Soonest opening first. Each row shows the date registration opens.
    const string ComingUpSql = @"
        SELECT TOP (6) u.*
        FROM (
            SELECT s.ProgramName, s.RegistrationStart, s.DateInformation
            FROM dbo.Season s
            WHERE s.OrganizationKey = @OrganizationKey
              AND s.SeasonStatus = 'A'
              AND s.RegistrationStart > GETDATE()
            UNION ALL
            SELECT c.EventName, c.EventStartDate, 'Special Event'
            FROM dbo.SpecialEventConfigure c
            WHERE c.OrganizationKey = @OrganizationKey
              AND c.EventStatus = 'A'
              AND c.EventStartDate > GETDATE()
        ) u
        ORDER BY u.RegistrationStart, u.ProgramName";

    protected void Page_Load(object sender, EventArgs e)
    {
        int orgKey;
        var hasOrg = int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey);
        NoticeList.DataSource = hasOrg ? Query(NoticeSql, OrgParam(orgKey), "WebsiteNotices") : new DataTable();
        NoticeList.DataBind();
        OpenList.DataSource = hasOrg ? Query(OpenSql, OrgParam(orgKey), "OpenForRegistration") : new DataTable();
        OpenList.DataBind();
        ComingUpList.DataSource = hasOrg ? Query(ComingUpSql, OrgParam(orgKey), "Season") : new DataTable();
        ComingUpList.DataBind();
    }

    static SqlParameter OrgParam(int orgKey)
    {
        return new SqlParameter("@OrganizationKey", SqlDbType.Int) { Value = orgKey };
    }

    protected string AgendaDetail(object dateInfo)
    {
        var text = Convert.ToString(dateInfo).Trim();
        return "Registration opens" + (text.Length > 0 ? " &middot; " + HttpUtility.HtmlEncode(text) : "");
    }

    // Runs a query against the "EllisRec" connection string. Returns an empty table if the connection
    // string is missing or the database can't be reached, so the page still renders.
    DataTable Query(string sql, SqlParameter param, string traceCategory)
    {
        var table = new DataTable();
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        if (cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)) { return table; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand(sql, conn))
            using (var da = new SqlDataAdapter(cmd))
            {
                if (param != null) { cmd.Parameters.Add(param); }
                da.Fill(table);
            }
        }
        catch (Exception ex)
        {
            Trace.Warn(traceCategory, "Query failed", ex);
            table.Clear();
        }
        return table;
    }

    // ---- Open for registration card helpers ----
    // Card picture chosen in Jarvis (Configuration > Website > Program Card Pictures). Season.ProgramCardPicture
    // is relative to the organization's Jarvis document folder (appSettings "ProgramPictureBaseUrl").
    protected string PictureUrl(object picture)
    {
        var file = Convert.ToString(picture).Trim();
        var baseUrl = ConfigurationManager.AppSettings["ProgramPictureBaseUrl"];
        return file.Length == 0 || string.IsNullOrEmpty(baseUrl) ? "" : baseUrl.TrimEnd('/') + "/" + file;
    }

    protected string CardMedia(object picture, object category)
    {
        var url = PictureUrl(picture);
        return url.Length > 0
            ? "<img src=\"" + HttpUtility.HtmlAttributeEncode(url) + "\" alt=\"\" loading=\"lazy\" />"
            : "<span class=\"pcard-media-word\" aria-hidden=\"true\">" + HttpUtility.HtmlEncode(Convert.ToString(category).Trim()) + "</span>";
    }

    protected string Deadline(object regEnd)
    {
        return regEnd is DateTime ? ((DateTime)regEnd).ToString("MMM d, yyyy") : "";
    }

    // Matches the client-side badges: "Closing Soon" in the final 14 days, otherwise "Registration Open".
    protected string BadgeKey(object regEnd)
    {
        if (!(regEnd is DateTime)) { return "open"; }
        return (((DateTime)regEnd).Date - DateTime.Today).TotalDays <= 14 ? "closing" : "open";
    }

    protected string BadgeLabel(object regEnd)
    {
        return BadgeKey(regEnd) == "closing" ? "Closing Soon" : "Registration Open";
    }

    // One <div><dt>/<dd></div> row of the facts list; omitted when the value is blank.
    protected string Fact(string label, object value)
    {
        var text = Convert.ToString(value).Trim();
        if (text.Length == 0) { return ""; }
        return "<div><dt>" + label + "</dt><dd>" + HttpUtility.HtmlEncode(text) + "</dd></div>";
    }

    protected string AgeChip(object value)
    {
        var text = Convert.ToString(value).Trim();
        if (text.Length == 0) { return ""; }
        return "<ul class=\"pcard-chips\" aria-label=\"Who it is for\"><li>" + HttpUtility.HtmlEncode(text) + "</li></ul>";
    }

    // Special events have their own online registration page.
    protected string RegisterUrl(object kind)
    {
        return (string)kind == "event"
            ? "https://www.jarvisregister.com/specialevents/specialevent.aspx?org=ellisrec"
            : "https://www.jarvisregister.com/default.aspx?org=ellisrec";
    }

    // First line of a special event's description. The rest is on the Special Events page.
    protected string EventSummary(object description)
    {
        var text = Convert.ToString(description).Trim().Split('\r', '\n')[0].Trim();
        return text.Length == 0 ? "" : "<p class=\"pcard-summary\">" + HttpUtility.HtmlEncode(text) + "</p>";
    }

    protected string Cost(object value)
    {
        var text = Convert.ToString(value).Trim();
        if (text.Length == 0) { return ""; }
        var css = System.Text.RegularExpressions.Regex.IsMatch(text, @"^(\$|free)", System.Text.RegularExpressions.RegexOptions.IgnoreCase)
            ? "pcard-price" : "pcard-price pcard-price--text";
        return "<p class=\"" + css + "\"><span class=\"sr-only\">Cost: </span>" + HttpUtility.HtmlEncode(text) + "</p>";
    }

    // Body is plain text: HTML-encoded, blank lines start a new paragraph, single line breaks are kept.
    protected string Paragraphs(object body)
    {
        var text = Convert.ToString(body).Replace("\r\n", "\n").Trim();
        if (text.Length == 0) { return ""; }
        var sb = new System.Text.StringBuilder();
        foreach (var para in System.Text.RegularExpressions.Regex.Split(text, @"\n\s*\n"))
        {
            sb.Append("<p>").Append(HttpUtility.HtmlEncode(para.Trim()).Replace("\n", "<br />")).Append("</p>");
        }
        return sb.ToString();
    }

    // Optional link. Only http(s), mailto:, tel: and site-relative URLs are allowed.
    protected string LinkHtml(object url, object text)
    {
        var href = Convert.ToString(url).Trim();
        if (href.Length == 0) { return ""; }
        var ok = href.StartsWith("http://", StringComparison.OrdinalIgnoreCase)
              || href.StartsWith("https://", StringComparison.OrdinalIgnoreCase)
              || href.StartsWith("mailto:", StringComparison.OrdinalIgnoreCase)
              || href.StartsWith("tel:", StringComparison.OrdinalIgnoreCase)
              || (!href.Contains(":") && !href.StartsWith("//"));
        if (!ok) { return ""; }
        var label = Convert.ToString(text).Trim();
        if (label.Length == 0) { label = "More information"; }
        var external = href.StartsWith("http", StringComparison.OrdinalIgnoreCase);
        return "<a class=\"notice-link\" href=\"" + HttpUtility.HtmlAttributeEncode(href) + "\"" +
               (external ? " target=\"_blank\" rel=\"noopener\"" : "") + ">" + HttpUtility.HtmlEncode(label) + "</a>";
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <section class="hero" aria-labelledby="hero-title">
        <div class="hero-slides" data-slideshow data-interval="6000" aria-roledescription="carousel" aria-label="Photos from Ellis Rec programs">
            <img class="hero-img is-active" src="images/strike-zone.jpg" alt="Young catchers in full gear lined up on an Ellis ball field, seen through the backstop fence" aria-roledescription="slide" />
            <img class="hero-img" src="images/hero-fb-camp.jpg" alt="Railer Football youth campers in orange shirts posed with their coaches under a big shade tree" style="object-position: 50% 62%" aria-roledescription="slide" />
            <img class="hero-img" src="images/hero-jackie-stiles.jpg" alt="Basketball campers gathered at center court in the Ellis gym with their camp coach" style="object-position: 50% 58%" aria-roledescription="slide" />
            <img class="hero-img" src="images/hero-soccer.jpg" alt="An Ellis soccer team in orange jerseys lined up in front of the goal with their coaches" style="object-position: 50% 52%" aria-roledescription="slide" />
            <img class="hero-img" src="images/hero-sz-group.jpg" alt="Strike Zone baseball players and coaches standing in front of the backstop" style="object-position: 50% 70%" aria-roledescription="slide" />
        </div>
        <div class="wrap hero-enter">
            <span class="eyebrow" style="color: var(--orange)">Ellis Recreation Commission</span>
            <h1 id="hero-title">Get in <em>the game,</em> Ellis.</h1>
            <p>Sports, activities and community events for every age - all in one place. Find a program, see the details and sign up in minutes.</p>
            <div class="hero-actions">
                <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
                <a class="btn btn-ghost" href="https://heyzine.com/flip-book/d5b2df77f2.html" target="_blank" rel="noopener">View Program Guide</a>
            </div>
        </div>
    </section>

    <nav class="tiles" aria-label="Explore">
        <div class="wrap">
            <ul class="tile-grid">
                <li><a class="tile" href="Sports.aspx"><img src="images/basketball.jpg" alt="" /><span>Sports<small>Leagues, clinics &amp; camps</small></span></a></li>
                <li><a class="tile" href="Activities.aspx"><img src="images/crafts.jpg" alt="" /><span>Activities<small>Youth &amp; adult</small></span></a></li>
                <li><a class="tile" href="SpecialEvents.aspx"><img src="images/polar-express.jpg" alt="" /><span>Special Events<small>Holiday &amp; community</small></span></a></li>
                <li><a class="tile" href="Calendar.aspx"><img src="images/tile-calendar.svg" alt="" /><span>Calendar<small>Dates &amp; deadlines</small></span></a></li>
                <li><a class="tile" href="Forms.aspx"><img src="images/tile-forms.svg" alt="" /><span>Forms<small>Physicals, waivers &amp; more</small></span></a></li>
            </ul>
        </div>
    </nav>

    <section class="section" aria-labelledby="open-title">
        <div class="wrap">
            <div class="section-head">
                <div>
                    <span class="eyebrow">Sign up now</span>
                    <h2 id="open-title" class="swoosh">Open for registration</h2>
                </div>
                <a class="text-link" href="Sports.aspx">See every program</a>
            </div>
            <asp:ListView ID="OpenList" runat="server">
                <LayoutTemplate>
                    <div class="card-row">
                        <asp:PlaceHolder ID="itemPlaceholder" runat="server" />
                    </div>
                </LayoutTemplate>
                <ItemTemplate>
                    <article class="pcard" id="<%# Eval("Kind") %>-<%# Eval("ItemKey") %>" data-open="1">
                        <div class="pcard-media<%# PictureUrl(Eval("ProgramCardPicture")).Length > 0 ? "" : " pcard-media--word" %>">
                            <%# CardMedia(Eval("ProgramCardPicture"), Eval("ActivityCategory")) %>
                            <span class="badge badge--<%# BadgeKey(Eval("RegistrationEnd")) %>"><%# BadgeLabel(Eval("RegistrationEnd")) %></span>
                        </div>
                        <div class="pcard-body">
                            <p class="pcard-kicker"><%#: Eval("ActivityCategory") %></p>
                            <h3 class="pcard-title"><%#: Eval("ProgramName") %></h3>
                            <%# AgeChip(Eval("AgeRequirementText")) %>
                            <%# EventSummary(Eval("EventDescription")) %>
                            <dl class="pcard-facts">
                                <%# Fact("Deadline", Deadline(Eval("RegistrationEnd"))) %>
                                <%# Fact("Dates", Eval("DateInformation")) %>
                                <%# Fact("Location", Eval("ProgramLocation")) %>
                            </dl>
                        </div>
                        <div class="pcard-foot">
                            <%# Cost(Eval("CostInformation")) %>
                            <asp:PlaceHolder runat="server" Visible='<%# (string)Eval("Kind") == "event" %>'>
                                <a class="btn btn-ghost btn-sm" href="SpecialEvents.aspx#event-<%# Eval("ItemKey") %>">Details<span class="sr-only"> for <%#: Eval("ProgramName") %></span></a>
                            </asp:PlaceHolder>
                            <asp:PlaceHolder runat="server" Visible='<%# (int)Eval("CanRegister") == 1 %>'>
                                <a class="btn btn-primary btn-sm" href="<%# RegisterUrl(Eval("Kind")) %>" target="_blank" rel="noopener">Register<span class="sr-only"> for <%#: Eval("ProgramName") %></span></a>
                            </asp:PlaceHolder>
                        </div>
                    </article>
                </ItemTemplate>
                <EmptyDataTemplate>
                    <p class="muted">Nothing is open for registration right now. Check back soon or follow us on <a href="https://www.facebook.com/ellisrec.org/" target="_blank" rel="noopener">Facebook</a>.</p>
                </EmptyDataTemplate>
            </asp:ListView>
        </div>
    </section>

    <section class="section section--stone" aria-labelledby="upcoming-title">
        <div class="wrap split">
            <div>
                <div class="section-head">
                    <h2 id="upcoming-title" class="swoosh">Coming up</h2>
                    <a class="text-link" href="Calendar.aspx">Full calendar</a>
                </div>
                <asp:ListView ID="ComingUpList" runat="server">
                    <LayoutTemplate>
                        <ul class="agenda">
                            <asp:PlaceHolder ID="itemPlaceholder" runat="server" />
                        </ul>
                    </LayoutTemplate>
                    <ItemTemplate>
                        <li class="agenda-item">
                            <time class="agenda-date" datetime="<%# ((DateTime)Eval("RegistrationStart")).ToString("yyyy-MM-dd") %>"><span><%# ((DateTime)Eval("RegistrationStart")).ToString("MMM") %></span><strong><%# ((DateTime)Eval("RegistrationStart")).Day %></strong></time>
                            <div class="agenda-text">
                                <strong><%#: Eval("ProgramName") %></strong>
                                <p><%# AgendaDetail(Eval("DateInformation")) %></p>
                            </div>
                            <span class="agenda-tag">Opens</span>
                        </li>
                    </ItemTemplate>
                    <EmptyDataTemplate>
                        <ul class="agenda"><li class="muted">No upcoming programs posted yet. Check back soon.</li></ul>
                    </EmptyDataTemplate>
                </asp:ListView>
            </div>
            <aside class="notice-panel" aria-labelledby="notice-title">
                <h2 id="notice-title">Important Information</h2>
                <asp:ListView ID="NoticeList" runat="server">
                    <LayoutTemplate>
                        <ul class="notice-list">
                            <asp:PlaceHolder ID="itemPlaceholder" runat="server" />
                        </ul>
                    </LayoutTemplate>
                    <ItemTemplate>
                        <li class="notice">
                            <h3><%#: Eval("Title") %></h3>
                            <%# Paragraphs(Eval("Body")) %>
                            <%# LinkHtml(Eval("LinkUrl"), Eval("LinkText")) %>
                        </li>
                    </ItemTemplate>
                    <EmptyDataTemplate>
                        <p class="notice-empty">No notices right now. Questions? Call <a href="tel:7857263718">785.726.3718</a> or email <a href="mailto:ellisrec@gbta.net">ellisrec@gbta.net</a>.</p>
                    </EmptyDataTemplate>
                </asp:ListView>
            </aside>
        </div>
    </section>

    <section class="section" aria-labelledby="photos-title">
        <div class="wrap">
            <div class="section-head">
                <h2 id="photos-title" class="swoosh">Around the fields</h2>
                <a class="text-link" href="https://www.facebook.com/ellisrec.org/" target="_blank" rel="noopener">More on Facebook</a>
            </div>
            <ul class="photo-strip">
                <li><img src="images/vb-camp.jpg" alt="Thirty smiling volleyball campers posed in the Ellis gym" loading="lazy" /></li>
                <li><img src="images/34.jpg" alt="A coach kneels in a huddle with young softball players in green" loading="lazy" /></li>
                <li><img src="images/49.jpg" alt="A young girl in a batting helmet swings at a tee" loading="lazy" /></li>
                <li><img src="images/1.jpg" alt="A team in red jerseys with their coaches at the ballpark" loading="lazy" /></li>
                <li><img src="images/5.jpg" alt="A team in blue jerseys with their coaches at the ballpark" loading="lazy" /></li>
            </ul>
        </div>
    </section>

</asp:Content>
