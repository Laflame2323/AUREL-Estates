import "./globals.css";
import type { Metadata, Viewport } from "next";
export const metadata: Metadata = {title:"Global Trust Real Estate | Find a place to belong",description:"Explore homes, land, apartments and commercial property with Global Trust Real Estate in Jos, Nigeria."};
export default function RootLayout({children}:Readonly<{children:React.ReactNode}>){return <html lang="en"><body>{children}</body></html>}

export const viewport: Viewport = {width:"device-width", initialScale:1, viewportFit:"cover"};
