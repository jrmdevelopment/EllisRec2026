<%@ Page Title="Contact Us | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">We&apos;re here to help</span>
                <h1>Contact Us</h1>
                <p>Call, email or stop by the Ellis Recreation office at 1204 Washington, Ellis, KS 67637.</p>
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
            <div class="contact-card">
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

        <section class="panel" aria-labelledby="msg-title">
            <h2 id="msg-title" class="swoosh">Send a message</h2>
            <p class="muted" style="margin-bottom: 20px">Questions about a program, a refund or renting a facility? Fill this out and it will open as an email to our office.</p>
            <form id="contactForm" data-mailto="ellisrecoffice@gbta.net" data-subject="Ellis Rec website message" novalidate>
                <div class="field-grid">
                    <div class="field">
                        <label for="cName">Your name</label>
                        <input id="cName" name="name" type="text" autocomplete="name" required />
                    </div>
                    <div class="field">
                        <label for="cEmail">Email</label>
                        <input id="cEmail" name="email" type="email" autocomplete="email" required />
                    </div>
                    <div class="field">
                        <label for="cPhone">Phone (optional)</label>
                        <input id="cPhone" name="phone" type="tel" autocomplete="tel" />
                    </div>
                    <div class="field">
                        <label for="cTopic">Topic</label>
                        <select id="cTopic" name="topic">
                            <option>Sports</option>
                            <option>Activities</option>
                            <option>Special Events</option>
                            <option>Coaching</option>
                            <option>Facility request</option>
                            <option>Something else</option>
                        </select>
                    </div>
                    <div class="field field--full">
                        <label for="cMessage">Message</label>
                        <textarea id="cMessage" name="message" required></textarea>
                    </div>
                </div>
                <div class="form-actions">
                    <button type="submit" class="btn btn-primary">Send message</button>
                    <a href="Forms.aspx">Need the facilities request form?</a>
                </div>
                <p class="form-status" data-status role="status"></p>
            </form>
        </section>
    </div>

</asp:Content>
