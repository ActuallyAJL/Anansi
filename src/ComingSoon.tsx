const APP_NAME = "Anansi";
const HOME_URL = "https://leisurelabs.org";

/** Placeholder page, shown until the real app replaces it. */
export default function ComingSoon() {
  return (
    <main className="soon">
      <h1>Coming soon</h1>
      <p className="soon-app">{APP_NAME} isn't ready yet.</p>
      <a className="soon-home" href={HOME_URL}>
        Back to Leisure Labs
      </a>
    </main>
  );
}
