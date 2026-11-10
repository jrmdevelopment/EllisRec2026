<%@ Page Title="Activities | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Youth, adult &amp; 50+</span>
                <h1>Activities</h1>
                <p>Classes, fitness, card games and free fun for all ages. Everything we offer is listed below.</p>
            </div>
            <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
        </div>
    </header>

    <div class="program-browser" data-collection="activities"></div>

</asp:Content>
