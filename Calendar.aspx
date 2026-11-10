<%@ Page Title="Calendar | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Dates &amp; deadlines</span>
                <h1>Calendar</h1>
                <p>Games, classes, events and registration deadlines. Pick a day to see what&apos;s happening.</p>
            </div>
        </div>
    </header>

    <div class="wrap" data-render="calendar"></div>

</asp:Content>
