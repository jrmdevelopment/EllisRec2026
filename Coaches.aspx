<%@ Page Title="Coaches | Ellis Recreation Commission" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <header class="page-head">
        <div class="wrap">
            <div>
                <span class="eyebrow">Volunteer &amp; paid coaches</span>
                <h1>Coaches</h1>
                <p>Thank you for coaching in Ellis. Here&apos;s everything you need: practice scheduling, the head coach incentive and our party policy.</p>
            </div>
            <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Coach Application</a>
        </div>
    </header>

    <div class="wrap">
        <div class="prose-grid">
            <section class="panel" aria-labelledby="practice-title">
                <h2 id="practice-title" class="swoosh">Practice scheduling</h2>
                <ol class="steps">
                    <li>Check field or gym availability on the <a href="https://www.ellisrec.org/PracticeAvailability.aspx" target="_blank" rel="noopener">Practice Availability</a> calendar.</li>
                    <li>If your time is open, submit a <a href="https://www.ellisrec.org/PracticeRequest.aspx" target="_blank" rel="noopener">Practice Request</a>.</li>
                    <li>Requests are approved first come, first served.</li>
                    <li>Your reservation isn&apos;t approved until you receive an email confirmation. It will also appear on the availability calendar.</li>
                </ol>
                <h3>Sunday &amp; Wednesday practices</h3>
                <p>During the school year, Sunday practices may not start before 1:00 pm and Wednesday practices must end by 6:00 pm. When USD 388 cancels school for weather, all practices are cancelled.</p>
            </section>

            <section class="panel panel--dark" aria-labelledby="incentive-title">
                <h2 id="incentive-title" class="swoosh">Head coach incentive</h2>
                <p>Head coaches receive a credit for their dependent&apos;s registration fee on the team they coach. Jersey fees are not included.</p>
                <h3>To get your credit</h3>
                <ol class="steps">
                    <li>Register and pay the fee for the dependent you are coaching.</li>
                    <li>When the season ends, return all equipment and keys to the Ellis Recreation office.</li>
                </ol>
                <p>Once both steps are done, the credit is applied to your dependent&apos;s account.</p>
            </section>

            <section class="panel" aria-labelledby="party-title">
                <h2 id="party-title" class="swoosh">End-of-season party</h2>
                <p>A party isn&apos;t required. If you host one, Ellis Rec will reimburse up to <strong>$25.00</strong> of your expenses when you:</p>
                <ul class="ticks" style="margin-top: 14px">
                    <li>Report the party to the Rec office before it happens.</li>
                    <li>Take photos at the party and send them to the office.</li>
                    <li>Turn in receipts showing your expenses.</li>
                </ul>
            </section>
        </div>

        <h2 class="swoosh" style="font-size: 2rem; margin: 24px 0 20px">Coach resources</h2>
        <div class="resource-row">
            <a class="resource" href="https://opportunities.averity.com/EllisRec" target="_blank" rel="noopener">
                <strong>Background Check</strong><span>Required for all coaches - complete online</span>
            </a>
            <a class="resource" href="https://www.ellisrec.org/PracticeAvailability.aspx" target="_blank" rel="noopener">
                <strong>Practice Availability</strong><span>See open fields and gyms</span>
            </a>
            <a class="resource" href="https://www.ellisrec.org/PracticeRequest.aspx" target="_blank" rel="noopener">
                <strong>Practice Request</strong><span>Reserve a practice time</span>
            </a>
            <a class="resource" href="https://www.jarvisrec.com/documents/Ellis/National_Standards_for_Youth_Sports_2017.pdf" target="_blank" rel="noopener">
                <strong>Youth Sports Standards</strong><span>National Standards for Youth Sports (PDF)</span>
            </a>
        </div>
    </div>

</asp:Content>
