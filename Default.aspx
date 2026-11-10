<%@ Page Title="Ellis Recreation Commission | Ellis, Kansas" Language="C#" MasterPageFile="~/Site.master" AutoEventWireup="true" %>

<asp:Content ID="Main" ContentPlaceHolderID="MainContent" runat="server">

    <section class="hero" aria-labelledby="hero-title">
        <img class="hero-img" src="images/strike-zone.jpg" alt="Young catchers in full gear lined up on an Ellis ball field, seen through the backstop fence" />
        <div class="wrap hero-enter">
            <span class="eyebrow" style="color: var(--orange)">Ellis Recreation Commission</span>
            <h1 id="hero-title">Get in <em>the game,</em> Ellis.</h1>
            <p>Sports, activities and community events for every age - all in one place. Find a program, see the details and sign up in minutes.</p>
            <div class="hero-actions">
                <a class="btn btn-primary" href="https://www.jarvisregister.com/default.aspx?org=ellisrec" target="_blank" rel="noopener">Register / Account</a>
                <a class="btn btn-ghost" href="https://heyzine.com/flip-book/d5b2df77f2.html" target="_blank" rel="noopener">View Program Guide</a>
            </div>
        </div>
    </section>

    <nav class="tiles" aria-label="Explore">
        <div class="wrap">
            <ul class="tile-grid">
                <li><a class="tile tile--accent" href="Sports.aspx"><span>Sports<small>Leagues, clinics &amp; camps</small></span></a></li>
                <li><a class="tile" href="Activities.aspx"><img src="images/crafts.jpg" alt="" /><span>Activities<small>Youth, adult &amp; 50+</small></span></a></li>
                <li><a class="tile" href="SpecialEvents.aspx"><img src="images/polar-express.jpg" alt="" /><span>Special Events<small>Holiday &amp; community</small></span></a></li>
                <li><a class="tile" href="Calendar.aspx"><img src="images/5.jpg" alt="" /><span>Calendar<small>Dates &amp; deadlines</small></span></a></li>
                <li><a class="tile" href="Forms.aspx"><img src="images/vb-camp.jpg" alt="" /><span>Forms<small>Physicals, waivers &amp; more</small></span></a></li>
            </ul>
        </div>
    </nav>

    <section class="section" aria-labelledby="open-title">
        <div class="wrap">
            <div class="section-head">
                <div>
                    <span class="eyebrow">Sign up now</span>
                    <h2 id="open-title" class="swoosh">Open for registration</h2>
                </div>
                <a class="text-link" href="Sports.aspx">See every program</a>
            </div>
            <div class="card-row" data-render="open-now"></div>
        </div>
    </section>

    <section class="section section--stone" aria-labelledby="upcoming-title">
        <div class="wrap split">
            <div>
                <div class="section-head">
                    <h2 id="upcoming-title" class="swoosh">Coming up</h2>
                    <a class="text-link" href="Calendar.aspx">Full calendar</a>
                </div>
                <ul class="agenda" data-render="upcoming" data-limit="6"></ul>
            </div>
            <div class="promo">
                <h2>Coach. Ref. Volunteer.</h2>
                <p>Our programs run on parents and neighbors. Head coaches get their child&apos;s registration fee credited back after the season.</p>
                <div class="promo-actions">
                    <a class="btn btn-dark" href="Coaches.aspx">Coach information</a>
                    <a class="btn btn-ghost" href="Forms.aspx">Applications</a>
                </div>
            </div>
        </div>
    </section>

    <section class="section" aria-labelledby="photos-title">
        <div class="wrap">
            <div class="section-head">
                <h2 id="photos-title" class="swoosh">Around the fields</h2>
                <a class="text-link" href="https://www.facebook.com/ellisrec.org/" target="_blank" rel="noopener">More on Facebook</a>
            </div>
            <ul class="photo-strip">
                <li><img src="images/vb-camp.jpg" alt="Thirty smiling volleyball campers posed in the Ellis gym" loading="lazy" /></li>
                <li><img src="images/34.jpg" alt="A coach kneels in a huddle with young softball players in green" loading="lazy" /></li>
                <li><img src="images/49.jpg" alt="A young girl in a batting helmet swings at a tee" loading="lazy" /></li>
                <li><img src="images/1.jpg" alt="A team in red jerseys with their coaches at the ballpark" loading="lazy" /></li>
                <li><img src="images/5.jpg" alt="A team in blue jerseys with their coaches at the ballpark" loading="lazy" /></li>
            </ul>
        </div>
    </section>

</asp:Content>
