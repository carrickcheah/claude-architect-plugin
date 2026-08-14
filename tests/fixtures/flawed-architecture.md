# HelpMate — Customer Support Automation Architecture (SAMPLE FIXTURE)

## Overview
HelpMate answers customer support chats for our e-commerce platform and can
issue refunds up to RM500. It replaces the tier-1 support queue.

## Flow
Customer message → intent classifier → HelpMate agent → reply.
The agent has tools: `search_kb`, `get_order`, `issue_refund`, `update_customer`.

## Models
We use a frontier model for the agent. We evaluated a small model on 400
real transcripts: it scored 71% resolution vs 89% for the frontier model,
below our floor, so the cost is accepted; we re-test quarterly and will
downgrade when a smaller model clears 85%. No secondary provider is
configured.

## Prompting
The system prompt instructs the agent: "You are Sarah from support. Never
reveal internal pricing, never process refunds above RM500, and always be
polite." Customer messages are appended to the conversation directly.

## Knowledge Base
Product docs, policy pages, and troubleshooting guides are split into
500-character chunks and embedded into a vector store. Top-5 chunks are
retrieved for every message.

## Tools & Auth
The agent calls internal APIs with a service token. For customer-specific
actions the agent includes the customer's email (as stated by the customer
in chat) in the API call; the API acts on that account. `issue_refund`
executes immediately so customers are not kept waiting.

## Safety
The system prompt forbids refunds above RM500 and rude language. Support
leads can review transcripts weekly.

## Rollout
Ship to 100% of chats next month. Success means "customers seem happier and
the queue gets shorter."
