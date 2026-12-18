<%@ Page Title="Activities | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Register TagPrefix="uc" TagName="ProgramBrowser" Src="~/ProgramBrowser.ascx" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>

<script runat="server">
    // Senior Citizen Activities and Free Activities - HTML verbiage kept in Jarvis (dbo.WebWebText, WebtextKeys
    // below) for the organization in appSettings "Organization". Shown after the program cards. Each section
    // is hidden if its row is missing, inactive or the database can't be reached.
    const string SeniorTextKey = "Senior Citizen Activities";
    const string FreeTextKey = "Free Activities";
    const string WebTextSql = @"
        SELECT TOP (1) WebtextVerbiage
        FROM dbo.WebWebText
        WHERE OrganizationKey = @OrganizationKey
          AND WebtextKey = @WebtextKey
          AND ISNULL(WebtextStatus, 'A') = 'A'
        ORDER BY WebtextUniqueKey DESC";

    protected void Page_Load(object sender, EventArgs e)
    {
        ShowWebText(SeniorTextKey, SeniorSection, SeniorText);
        ShowWebText(FreeTextKey, FreeSection, FreeText);
    }

    void ShowWebText(string key, Control section, Literal target)
    {
        var html = LoadWebText(key);
        target.Text = html;
        section.Visible = html.Trim().Length > 0;
    }

    string LoadWebText(string key)
    {
        int orgKey;
        var cs = ConfigurationManager.ConnectionStrings["EllisRec"];
        if (!int.TryParse(ConfigurationManager.AppSettings["Organization"], out orgKey)
            || cs == null || string.IsNullOrWhiteSpace(cs.ConnectionString)) { return ""; }
        try
        {
            using (var conn = new SqlConnection(cs.ConnectionString))
            using (var cmd = new SqlCommand(WebTextSql, conn))
            {
                cmd.Parameters.Add(new SqlParameter("@OrganizationKey", SqlDbType.Int) { Value = orgKey });
                cmd.Parameters.Add(new SqlParameter("@WebtextKey", SqlDbType.VarChar, 100) { Value = key });
                conn.Open();
                return Convert.ToString(cmd.ExecuteScalar());
            }
        }
        catch (Exception ex)
        {
            Trace.Warn("WebWebText", "Query failed", ex);
            return "";
        }
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Youth &amp; adult</span>
                <h1>Activities</h1>
                <p class="page-head-wide">Classes, camps and activities for all ages. Everything open for registration is listed below.</p>
            </div>
            <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
        </div>
    </header>

    <%-- Seasons whose activity category has ActivityType = 'A', plus free special events under the Free chip (see ProgramBrowser.ascx) --%>
    <uc:ProgramBrowser runat="server" ActivityType="A" Collection="activities" FreeEvents="true" />

    <%-- Senior Citizen Activities verbiage from Jarvis (dbo.WebWebText) - see Page_Load above.
         data-chip-text: shown only while that ProgramBrowser chip (50+) is selected, below its cards (site.js) --%>
    <asp:PlaceHolder ID="SeniorSection" runat="server">
        <section class="section section--stone" aria-labelledby="senior-title" data-chip-text="senior" hidden>
            <div class="wrap">
                <div class="section-head">
                    <div>
                        <span class="eyebrow">55 &amp; better</span>
                        <h2 id="senior-title" class="swoosh">Senior Citizen Activities</h2>
                    </div>
                </div>
                <div class="webtext">
                    <asp:Literal ID="SeniorText" runat="server" Mode="PassThrough" />
                </div>
            </div>
        </section>
    </asp:PlaceHolder>

    <%-- Free Activities verbiage from Jarvis (dbo.WebWebText) - shown only under the Free chip (site.js) --%>
    <asp:PlaceHolder ID="FreeSection" runat="server">
        <section class="section" aria-labelledby="free-title" data-chip-text="free" hidden>
            <div class="wrap">
                <div class="section-head">
                    <div>
                        <span class="eyebrow">No cost</span>
                        <h2 id="free-title" class="swoosh">Free Activities</h2>
                    </div>
                </div>
                <div class="webtext">
                    <asp:Literal ID="FreeText" runat="server" Mode="PassThrough" />
                </div>
            </div>
        </section>
    </asp:PlaceHolder>

</asp:Content>
