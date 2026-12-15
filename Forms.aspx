<%@ Page Title="Forms | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>

<script runat="server">
    // Forms come from Jarvis (dbo.WebForm). Only active forms (FormStatus = 'A') show.
    const string FormSql = @"
        SELECT FormSubject, FormFilename, FormCategory
        FROM dbo.WebForm
        WHERE OrganizationKey = @OrganizationKey
          AND FormStatus = 'A'
          AND FormFilename <> ''
        ORDER BY DisplayOrder, FormSubject";

    const string Required = "Required for Sports";
    const string Registration = "Program Registration";
    const string Schedules = "Schedules";
    const string Rules = "Rules";
    const string Coaches = "Coaches, Jobs & Facilities";

    class FormItem
    {
        public string Title { get; set; }
        public string Url { get; set; }
        public string Note { get; set; }
    }

    class FormSection
    {
        public string Name { get; set; }
        public string Empty { get; set; }   // shown when the section has no forms; "" = hide the section
        public List<FormItem> Items { get; set; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        try
        {
            var sections = new List<FormSection> {
                Section(Required, ""),
                Section(Rules, "League and program rules will be posted here."),
                Section(Registration, ""),
                Section(Schedules, "No printable schedules are posted right now."),
                Section(Coaches, "")
            };
            foreach (DataRow r in LoadForms().Rows)
            {
                var title = Convert.ToString(r["FormSubject"]).Trim();
                var file = Convert.ToString(r["FormFilename"]).Trim();
                var name = SectionFor(Convert.ToString(r["FormCategory"]), title);
                sections.Find(s => s.Name == name).Items.Add(new FormItem {
                    Title = title,
                    Url = ConfigurationManager.AppSettings["ProgramPictureBaseUrl"].TrimEnd('/') + "/" + Uri.EscapeDataString(file),
                    Note = NoteFor(file)
                });
            }
            SectionList.DataSource = sections.FindAll(s => s.Items.Count > 0 || s.Empty.Length > 0);
            SectionList.DataBind();
        }
        catch (Exception ex)
        {
            Trace.Warn("Forms", "Could not load forms", ex);
            SectionList.Visible = false;
            LoadError.Visible = true;
        }
    }

    static FormSection Section(string name, string empty)
    {
        return new FormSection { Name = name, Empty = empty, Items = new List<FormItem>() };
    }

    // The Jarvis category decides the section when it has one. Most forms have none, so the title decides;
    // anything not recognized is treated as a registration form, the kind added most often.
    static string SectionFor(string category, string title)
    {
        var text = category.Trim().Length > 0 ? category : title;
        if (Has(text, "rules?")) { return Rules; }
        if (Has(text, "schedules?")) { return Schedules; }
        if (Has(text, "required|physicals?|concussion|ethics|waivers?|release")) { return Required; }
        if (Has(text, "applications?|requests?|standards|jobs?|coach(es|ing)?|facilit(y|ies)")) { return Coaches; }
        return Registration;
    }

    static bool Has(string text, string words)
    {
        return Regex.IsMatch(text, @"\b(" + words + @")\b", RegexOptions.IgnoreCase);
    }

    // Extra line under a form's title. Jarvis has no field for this.
    static string NoteFor(string file)
    {
        switch (file.ToLowerInvariant())
        {
            case "form-ppe.pdf": return "Required for tackle football and some HRC leagues";
            case "parent-student signoff.pdf": return "Parent & player sign-off";
            default: return "";
        }
    }

    static DataTable LoadForms()
    {
        using (var conn = new SqlConnection(ConfigurationManager.ConnectionStrings["EllisRec"].ConnectionString))
        using (var cmd = new SqlCommand(FormSql, conn))
        using (var da = new SqlDataAdapter(cmd))
        {
            cmd.Parameters.Add("@OrganizationKey", SqlDbType.Int).Value = int.Parse(ConfigurationManager.AppSettings["Organization"]);
            var table = new DataTable();
            da.Fill(table);
            return table;
        }
    }
</script>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Downloads</span>
                <h1>Forms</h1>
                <p class="page-head-wide">Every form in one place. Print, fill out and drop off at the Rec office, 1204 Washington, or email to <a href="mailto:ellisrecoffice@gbta.net">ellisrecoffice@gbta.net</a>.</p>
            </div>
        </div>
    </header>

    <asp:PlaceHolder ID="LoadError" runat="server" Visible="false">
        <div class="wrap page-note"><p>Forms can&apos;t be loaded right now. Please try again later or call <a href="tel:7857263718">785.726.3718</a>.</p></div>
    </asp:PlaceHolder>

    <asp:Repeater ID="SectionList" runat="server">
        <HeaderTemplate><div class="wrap forms-layout"></HeaderTemplate>
        <ItemTemplate>
            <section class="form-group">
                <h2 class="swoosh"><%#: Eval("Name") %></h2>
                <asp:PlaceHolder runat="server" Visible='<%# (int)Eval("Items.Count") == 0 %>'>
                    <p class="muted"><%#: Eval("Empty") %></p>
                </asp:PlaceHolder>
                <asp:Repeater runat="server" DataSource='<%# Eval("Items") %>' Visible='<%# (int)Eval("Items.Count") > 0 %>'>
                    <HeaderTemplate><ul class="form-list"></HeaderTemplate>
                    <ItemTemplate>
                        <li>
                            <a href="<%#: Eval("Url") %>" target="_blank" rel="noopener">
                                <span class="form-icon" aria-hidden="true">PDF</span>
                                <span class="form-text"><strong><%#: Eval("Title") %></strong><%# Eval("Note").ToString().Length > 0 ? "<small>" + HttpUtility.HtmlEncode(Eval("Note")) + "</small>" : "" %></span>
                                <span class="form-go" aria-hidden="true">&#8599;</span>
                                <span class="sr-only"> (PDF, opens in a new tab)</span>
                            </a>
                        </li>
                    </ItemTemplate>
                    <FooterTemplate></ul></FooterTemplate>
                </asp:Repeater>
            </section>
        </ItemTemplate>
        <FooterTemplate></div></FooterTemplate>
    </asp:Repeater>

</asp:Content>
