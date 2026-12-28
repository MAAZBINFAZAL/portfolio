import React from "react";
import Hero from "./components/Hero";
import About from "./components/About";
import Skills from "./components/Skills & Technologies";
import Projects from "./components/Projects";
import Contact from "./components/Contact";
import Education from "./components/Education";
import WorkExperience from "./components/WorkExperience";
import Certificates from "./components/Certificates"; // ✅ Import Certificates

export default function App() {
  return (
    <div className="min-h-screen bg-gray-900 text-white">
      <div className="max-w-5xl mx-auto px-4">
        <Hero />
        <About />
        <Education /> {/* ✅ Education now included */}
        <WorkExperience />
        <Skills />
        <section id="biomedical-research" className="my-10 rounded-2xl border border-gray-700 bg-gray-800 p-6 sm:p-8">
          <p className="text-sm font-semibold uppercase tracking-widest text-teal-300">Research · MATLAB and Python</p>
          <h2 className="my-3 text-3xl font-bold">Biomedical imaging</h2>
          <p className="mb-5 max-w-2xl text-gray-300">How closely do automated tissue measurements match manual outlines? Explore my work on myocardial infarct quantification and CT kidney segmentation.</p>
          <div className="flex flex-wrap gap-5 text-teal-300">
            <a className="hover:underline" href="/research/">Explore both studies →</a>
            <a className="hover:underline" href="/research/#code">Browse source code →</a>
          </div>
        </section>
        <Projects />
        <Certificates /> {/* ✅ Certificates & Licenses section */}
        <Contact />

        {/* Footer */}
        <footer className="py-8 text-center text-gray-400">
          © {new Date().getFullYear()} Maaz Bin Fazal. All rights reserved.
        </footer>
      </div>
    </div>
  );
}
