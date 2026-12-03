const properties = [
  { id: "01", name: "The Hillcrest Residence", type: "Luxury family home", location: "Rayfield, Jos", price: "₦185,000,000", beds: "5 beds", baths: "5 baths", size: "Private compound", image: "https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?auto=format&fit=crop&w=1400&q=85", tag: "FEATURED" },
  { id: "02", name: "The Cedar House", type: "Contemporary residence", location: "Old GRA, Jos", price: "₦92,000,000", beds: "4 beds", baths: "4 baths", size: "Spacious garden", image: "https://images.unsplash.com/photo-1600566753086-00f18fb6b3ea?auto=format&fit=crop&w=1400&q=85", tag: "NEW LISTING" },
  { id: "03", name: "The Plateau View", type: "Residential land", location: "Du, Jos South", price: "₦28,500,000", beds: "900 sqm", baths: "Verified demo", size: "Elevated setting", image: "https://images.unsplash.com/photo-1500382017468-9049fed747ef?auto=format&fit=crop&w=1400&q=85", tag: "LAND" },
];

export default function Home() {
  return <main>
    <div className="announcement">A considered approach to property in Jos, Plateau State <span>↗</span></div>
    <nav className="nav shell">
      <a className="brand" href="#"><span className="brand-mark">A</span><span>AUREL <small>ESTATES</small></span></a>
      <div className="nav-links"><a href="#properties">Properties</a><a href="#approach">Our approach</a><a href="#contact">Contact</a></div>
      <a className="nav-cta" href="#contact">Arrange a viewing <span>↗</span></a>
    </nav>
    <section className="hero">
      <div className="hero-image" />
      <div className="hero-shade" />
      <div className="hero-content shell">
        <p className="eyebrow light">PROPERTY, WITH PERSPECTIVE · JOS, NIGERIA</p>
        <h1>Find a place<br/>to <em>belong.</em></h1>
        <p className="hero-copy">Thoughtfully selected homes, land and investment opportunities in the places that make Jos feel like home.</p>
        <div className="hero-actions"><a className="button button-gold" href="#properties">Explore properties <span>↗</span></a><a className="text-link light-link" href="#approach">Discover AUREL <span>↓</span></a></div>
        <div className="hero-foot"><span>01 — 03&nbsp;&nbsp; SELECTED PROPERTY</span><span>RAYFIELD · OLD GRA · JOS SOUTH</span></div>
      </div>
      <div className="hero-stamp"><span>THE AUREL EDIT</span><b>JOS</b><span>PLATEAU STATE</span></div>
    </section>
    <section className="intro shell" id="approach">
      <div><p className="eyebrow">A MORE PERSONAL PROPERTY EXPERIENCE</p><h2>Good property decisions<br/>begin with <em>good perspective.</em></h2></div>
      <div className="intro-copy"><p>Finding the right property is about more than an address. It is about understanding the neighbourhood, the details and the possibilities that make a place right for you.</p><a className="text-link" href="#contact">Let’s find your place <span>↗</span></a></div>
    </section>
    <section className="properties-section" id="properties">
      <div className="shell">
        <div className="section-heading"><div><p className="eyebrow">A CURATED COLLECTION · JOS</p><h2>Places worth<br/><em>coming home to.</em></h2></div><a className="text-link" href="#contact">Enquire about a property <span>↗</span></a></div>
        <div className="property-grid">{properties.map((p) => <article className="property-card" key={p.id}>
          <a className="property-image" href="#contact" style={{backgroundImage:`url("${p.image}")`}}><span className="property-tag">{p.tag}</span><span className="image-arrow">↗</span></a>
          <div className="property-meta"><span>{p.type}</span><span>{p.id} / 03</span></div>
          <h3>{p.name}</h3><p className="property-location">⌖ &nbsp;{p.location}</p><div className="property-details"><span>{p.beds}</span><span>{p.baths}</span><span>{p.size}</span></div>
          <div className="property-price"><strong>{p.price}</strong><a href="#contact">Enquire ↗</a></div>
        </article>)}</div>
        <p className="demo-note">DEMO PREVIEW · Property names, images and prices are illustrative and must be replaced with verified company listings before launch.</p>
      </div>
    </section>
    <section className="statement shell"><p className="eyebrow">LOCAL KNOWLEDGE. THOUGHTFUL SERVICE.</p><h2>Rooted in Jos.<br/><em>Ready for what’s next.</em></h2><p>From first viewing to final decision, our focus is helping you move forward with clarity and confidence.</p></section>
    <section className="contact-section" id="contact"><div className="shell contact-inner"><div><p className="eyebrow light">YOUR NEXT CHAPTER STARTS HERE</p><h2>Let’s talk<br/><em>property.</em></h2><p>Tell us what you are looking for. Our team will help you explore the possibilities.</p></div><div className="contact-card"><span className="eyebrow">START A CONVERSATION</span><a href="mailto:hello@aurel-estates.example">hello@aurel-estates.example <b>↗</b></a><a href="tel:+2340000000000">+234 000 000 0000 <b>↗</b></a><small>Demo contact details — replace before presentation.</small></div></div></section>
    <footer className="footer shell"><a className="brand" href="#"><span className="brand-mark">A</span><span>AUREL <small>ESTATES</small></span></a><span>JOS, PLATEAU STATE · NIGERIA</span><span>© 2026 AUREL ESTATES · DEMO</span><a href="/dashboard">Manager access ↗</a></footer>
  </main>;
}
