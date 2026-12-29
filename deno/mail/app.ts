import { Hono } from "hono";
import { logger as honoLogger } from "hono/logger";

import { ILogger } from "@crupest/base/log";

import {
  AliasRecipientMailHook,
  FallbackRecipientHook,
  MailDeliverer,
  RecipientFromHeadersHook,
} from "./mail.ts";
import { DovecotMailDeliverer } from "./dovecot.ts";
import { DumbSmtpServer } from "./dumb-smtp-server.ts";

export function createInbound(
  {
    logger,
    fallback,
    mailDomain,
    aliasFile,
    ldaPath,
    doveadmPath,
  }: {
    logger: ILogger;
    fallback: string[];
    mailDomain: string;
    aliasFile: string;
    ldaPath: string;
    doveadmPath: string;
  },
) {
  const deliverer = new DovecotMailDeliverer({ logger, ldaPath, doveadmPath });
  deliverer.preHooks.push(
    new RecipientFromHeadersHook(mailDomain),
    new FallbackRecipientHook(new Set(fallback)),
    new AliasRecipientMailHook(aliasFile),
  );
  return deliverer;
}

export function createHono({ logger, outbound, inbound }: {
  logger: ILogger;
  outbound: MailDeliverer;
  inbound: MailDeliverer;
}) {
  const hono = new Hono();

  hono.onError((err, c) => {
    logger.error("Hono handler threw an uncaught error.", err);
    return c.json({ message: "Server error, check its log." }, 500);
  });
  const requestLogger = honoLogger();
  hono.use((context, next) =>
    // To avoid /health being logged
    context.req.path === "/health" ? next() : requestLogger(context, next)
  );
  hono.get("/health", (context) => context.text("OK"));
  hono.post("/send/raw", async (context) => {
    const body = await context.req.text();
    if (body.trim().length === 0) {
      return context.json({ message: "Can't send an empty mail." }, 400);
    } else {
      const result = await outbound.deliver({ mail: body });
      return context.json({
        newMessageId: result.newMessageId,
      });
    }
  });
  hono.post("/receive/raw", async (context) => {
    await inbound.deliver({ mail: await context.req.text() });
    return context.json({ message: "Done!" });
  });

  return hono;
}

export function createSmtp(
  { logger, outbound }: { logger: ILogger; outbound: MailDeliverer },
) {
  return new DumbSmtpServer(logger, outbound);
}

export async function sendMail(port: number) {
  const decoder = new TextDecoder();
  let text = "";
  for await (const chunk of Deno.stdin.readable) {
    text += decoder.decode(chunk);
  }

  const res = await fetch(`http://127.0.0.1:${port}/send/raw`, {
    method: "post",
    body: text,
  });
  const fn = res.ok ? "info" : "error";
  console[fn](res);
  console[fn](await res.text());
  if (!res.ok) Deno.exit(-1);
}
