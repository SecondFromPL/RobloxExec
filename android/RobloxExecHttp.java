package com.roblox.client.startup;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import org.json.JSONObject;

public final class RobloxExecHttp {
    private RobloxExecHttp() {}

    public static byte[] fetchPanelBundle(String address) throws Exception {
        URL url = checkedUrl(address);
        for (int redirects = 0; redirects < 5; redirects++) {
            HttpURLConnection connection = (HttpURLConnection)url.openConnection();
            connection.setInstanceFollowRedirects(false);
            connection.setUseCaches(false);
            connection.setConnectTimeout(15000);
            connection.setReadTimeout(20000);
            connection.setRequestProperty("User-Agent", "RobloxExec/750");
            connection.setRequestProperty("Cache-Control", "no-cache");
            try {
                int status = connection.getResponseCode();
                if (status >= 300 && status < 400 && connection.getHeaderField("Location") != null) {
                    url = checkedUrl(new URL(url, connection.getHeaderField("Location")).toString());
                    continue;
                }
                if (status != 200) throw new IOException("Panel download HTTP " + status);
                ByteArrayOutputStream output = new ByteArrayOutputStream();
                try (InputStream input = connection.getInputStream()) {
                    byte[] bytes = new byte[8192];
                    int count;
                    while ((count = input.read(bytes)) != -1) {
                        if (output.size() + count > 131072) throw new IOException("Panel bundle too large");
                        output.write(bytes, 0, count);
                    }
                }
                return output.toByteArray();
            } finally {
                connection.disconnect();
            }
        }
        throw new IOException("Too many redirects");
    }

    private static URL checkedUrl(String value) throws Exception {
        URL url = new URL(value);
        String host = url.getHost();
        if (!"https".equalsIgnoreCase(url.getProtocol()) ||
            !("api.github.com".equalsIgnoreCase(host) ||
              "raw.githubusercontent.com".equalsIgnoreCase(host))) {
            throw new IOException("Only repository HTTPS hosts are allowed");
        }
        return url;
    }

    public static byte[] execute(byte[] encoded) throws Exception {
        JSONObject options = new JSONObject(new String(encoded, StandardCharsets.UTF_8));
        if (!"GET".equals(options.optString("Method", "GET"))) {
            throw new IOException("Only GET requests are supported");
        }
        URL url = checkedUrl(options.getString("Url"));
        for (int redirects = 0; redirects < 5; redirects++) {
            HttpURLConnection connection = (HttpURLConnection)url.openConnection();
            connection.setInstanceFollowRedirects(false);
            connection.setConnectTimeout(15000);
            connection.setReadTimeout(20000);
            connection.setRequestProperty("User-Agent", "RobloxExec/1");
            connection.setRequestProperty("Accept", "application/json, text/plain");
            try {
                int status = connection.getResponseCode();
                if (status >= 300 && status < 400 && connection.getHeaderField("Location") != null) {
                    url = checkedUrl(new URL(url, connection.getHeaderField("Location")).toString());
                    continue;
                }
                ByteArrayOutputStream output = new ByteArrayOutputStream();
                InputStream stream = status < 400 ? connection.getInputStream() : connection.getErrorStream();
                if (stream != null) {
                    try (InputStream input = stream) {
                        byte[] bytes = new byte[8192];
                        int count;
                        while ((count = input.read(bytes)) != -1) {
                            if (output.size() + count > 262144) throw new IOException("Response too large");
                            output.write(bytes, 0, count);
                        }
                    }
                }
                JSONObject result = new JSONObject();
                result.put("Success", status >= 200 && status < 300);
                result.put("StatusCode", status);
                result.put("StatusMessage", connection.getResponseMessage());
                result.put("Body", new String(output.toByteArray(), StandardCharsets.UTF_8));
                return result.toString().getBytes(StandardCharsets.UTF_8);
            } finally {
                connection.disconnect();
            }
        }
        throw new IOException("Too many redirects");
    }
}
