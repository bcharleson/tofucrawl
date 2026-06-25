/**
 * LinkedIn scrape preset for TofuCrawl.
 *
 * LinkedIn requires an authenticated session (li_at cookie) and a residential/sticky
 * proxy. Export cookies from a logged-in browser session and pass them via the
 * scrape API headers or the `cookies` array on the Playwright microservice.
 */

export type LinkedInCookie = {
  name: string;
  value: string;
  domain?: string;
  path?: string;
};

export type LinkedInScrapeOptions = {
  url: string;
  liAt: string;
  jsessionId?: string;
  waitFor?: number;
  timeout?: number;
};

/** Build Cookie header value from LinkedIn session tokens. */
export function buildLinkedInCookieHeader(options: {
  liAt: string;
  jsessionId?: string;
}): string {
  const parts = [`li_at=${options.liAt}`];
  if (options.jsessionId) {
    parts.push(`JSESSIONID="${options.jsessionId}"`);
  }
  return parts.join("; ");
}

/** Build explicit cookie objects for Playwright context seeding. */
export function buildLinkedInCookies(liAt: string, jsessionId?: string): LinkedInCookie[] {
  const cookies: LinkedInCookie[] = [
    { name: "li_at", value: liAt, domain: ".linkedin.com", path: "/" },
  ];
  if (jsessionId) {
    cookies.push({
      name: "JSESSIONID",
      value: jsessionId,
      domain: ".www.linkedin.com",
      path: "/",
    });
  }
  return cookies;
}

/** Playwright microservice preset applied when site_preset=linkedin. */
export const LINKEDIN_PLAYWRIGHT_PRESET = {
  wait_after_load: 5000,
  timeout: 45000,
  check_selector: "main, .scaffold-layout__main, #main-content",
  headers: {
    "Accept-Language": "en-US,en;q=0.9",
    Accept:
      "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
  },
} as const;

/** Firecrawl /v1/scrape request body for a LinkedIn profile or company page. */
export function buildLinkedInScrapeRequest(options: LinkedInScrapeOptions) {
  return {
    url: options.url,
    formats: ["markdown", "html"],
    onlyMainContent: true,
    waitFor: options.waitFor ?? LINKEDIN_PLAYWRIGHT_PRESET.wait_after_load,
    timeout: options.timeout ?? LINKEDIN_PLAYWRIGHT_PRESET.timeout,
    headers: {
      Cookie: buildLinkedInCookieHeader({
        liAt: options.liAt,
        jsessionId: options.jsessionId,
      }),
      ...LINKEDIN_PLAYWRIGHT_PRESET.headers,
    },
    // Use stealth proxy tier when configured on the server
    proxy: "stealth",
  };
}

export function isLinkedInUrl(url: string): boolean {
  try {
    const host = new URL(url).hostname.toLowerCase();
    return host === "linkedin.com" || host.endsWith(".linkedin.com");
  } catch {
    return false;
  }
}
