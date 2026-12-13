import { useEffect } from "react";
import AppRoutes from "./routes/AppRoutes";
import { GATEWAY_ORIGIN } from "./api/client";

function App() {
    useEffect(() => {
        // Pre-warm sleeping cloud services on initial app load
        if (typeof window !== "undefined" && !window.location.hostname.includes("localhost")) {
            const urls = [
                `${GATEWAY_ORIGIN}/actuator/health`,
                `${GATEWAY_ORIGIN}/api/v1/auth/login`,
                `${GATEWAY_ORIGIN}/api/v1/safety/safe-zones`,
                `${GATEWAY_ORIGIN}/api/v1/ml/marked-zones`
            ];
            urls.forEach((url) => {
                fetch(url, { mode: "cors" }).catch(() => {});
            });
        }
    }, []);

    return <AppRoutes />;
}

export default App;
