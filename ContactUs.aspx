<%@ Page Title="Contact Us | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">We&apos;re here to help</span>
                <h1>Contact Us</h1>
                <p class="page-head-wide">Call, email or stop by the Ellis Recreation office at 1204 Washington, Ellis, KS 67637.</p>
            </div>
        </div>
    </header>

    <div class="wrap contact-layout">
        <div class="contact-cards">
            <div class="contact-card">
                <span class="role">Call the office</span>
                <a class="contact-big" href="tel:7857263718">785.726.3718</a>
                <span class="muted">Fax 785.726.3119</span>
            </div>
            <div class="contact-card">
                <span class="role">ERC Superintendent</span>
                <h2>Daniel Pyle</h2>
                <a href="mailto:ellisrec@gbta.net">ellisrec@gbta.net</a>
            </div>
            <div class="contact-card">
                <span class="role">Program Director, CYSA</span>
                <h2>Katie Armstrong</h2>
                <a href="mailto:ellisrecoffice@gbta.net">ellisrecoffice@gbta.net</a>
            </div>
            <div class="contact-card contact-card--wide">
                <span class="role">Board of Directors</span>
                <ul class="board-list">
                    <li>Dena Patee <span>President</span></li>
                    <li>Devin Jacques <span>Vice President</span></li>
                    <li>Emily Mattheyer <span>Secretary / Treasurer</span></li>
                    <li>John Waltz <span>Board Member</span></li>
                    <li>Barbara Perkins <span>Board Member</span></li>
                </ul>
            </div>
        </div>
    </div>

</asp:Content>
