import { Component } from 'react';
import { ShieldAlert, RotateCw, Home } from 'lucide-react';

export class ErrorBoundary extends Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch(error, errorInfo) {
    console.error('[Victorio Clinical ErrorBoundary]', error, errorInfo);
  }

  handleReload = () => {
    if (typeof window !== 'undefined') {
      window.location.reload();
    }
  };

  handleReturnHome = () => {
    this.setState({ hasError: false });
    if (typeof window !== 'undefined') {
      window.location.assign('/');
    }
  };

  render() {
    if (this.state.hasError) {
      return (
        <div className="flex min-h-screen items-center justify-center bg-[#FAF9FC] px-4 py-12 text-[#00142F]">
          <div className="w-full max-w-md rounded-2xl border border-[#C4C6CF] bg-white p-8 text-center shadow-sm">
            <div className="mx-auto flex h-12 w-12 items-center justify-center rounded-xl bg-[#BA1A1A]/10 text-[#BA1A1A]">
              <ShieldAlert className="h-6 w-6" />
            </div>
            <span className="mt-4 inline-block rounded-full bg-[#118AB2]/15 px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-[#118AB2]">
              Victorio Clinical Safeguard
            </span>
            <h1 className="mt-2 text-xl font-extrabold">
              Workspace Encountered an Unexpected Error
            </h1>
            <p className="mt-2 text-xs leading-relaxed text-[#464B71]">
              Your clinical session and saved patient records remain safe. Reload the dashboard to restore your workspace, or return to the home page.
            </p>
            <div className="mt-6 flex flex-col gap-2.5 sm:flex-row sm:justify-center">
              <button
                type="button"
                onClick={this.handleReload}
                className="inline-flex min-h-[42px] items-center justify-center gap-2 rounded-lg bg-[#00142F] px-4 py-2 text-xs font-bold text-white hover:bg-[#0F294A]"
              >
                <RotateCw className="h-4 w-4" />
                <span>Reload Dashboard</span>
              </button>
              <button
                type="button"
                onClick={this.handleReturnHome}
                className="inline-flex min-h-[42px] items-center justify-center gap-2 rounded-lg border border-[#C4C6CF] bg-white px-4 py-2 text-xs font-bold text-[#00142F] hover:bg-[#F5F3F6]"
              >
                <Home className="h-4 w-4" />
                <span>Return Home</span>
              </button>
            </div>
          </div>
        </div>
      );
    }

    return this.props.children;
  }
}

export default ErrorBoundary;
