<%@ Page Title="Special Events | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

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

    <div class="program-browser" data-collection="events"></div>

</asp:Content>
