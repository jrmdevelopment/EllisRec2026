<%@ Page Title="Activities | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>
<%@ Register TagPrefix="uc" TagName="ProgramBrowser" Src="~/ProgramBrowser.ascx" %>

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

    <%-- Seasons whose activity category has ActivityType = 'A' (see ProgramBrowser.ascx) --%>
    <uc:ProgramBrowser runat="server" ActivityType="A" Collection="activities" />

</asp:Content>
