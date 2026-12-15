<%@ Page Title="Sports | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Register TagPrefix="uc" TagName="ProgramBrowser" Src="~/ProgramBrowser.ascx" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Youth &amp; adult leagues</span>
                <h1>Sports</h1>
                <p class="page-head-wide">Every league open for registration, on one page. Filter by youth or adult to find yours.</p>
            </div>
            <div class="page-head-actions">
                <a class="btn btn-ghost" href="SchedulesStandings.aspx">Schedules &amp; Standings</a>
                <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
            </div>
        </div>
    </header>

    <%-- Seasons whose activity category has ActivityType = 'L' (see ProgramBrowser.ascx) --%>
    <uc:ProgramBrowser runat="server" ActivityType="L" Collection="sports" />

</asp:Content>
