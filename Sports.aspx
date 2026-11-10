<%@ Page Title="Sports | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Youth leagues &amp; clinics</span>
                <h1>Sports</h1>
                <p>Every sport, every age group, every deadline - on one page. Filter by sport or search for a grade.</p>
            </div>
            <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
        </div>
    </header>

    <div class="program-browser" data-collection="sports"></div>

</asp:Content>
