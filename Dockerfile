# ─────────────────────────────────────────────────────────
# Stage 1 — Build the React frontend
# ─────────────────────────────────────────────────────────
FROM node:18-alpine AS frontend-builder

WORKDIR /app/frontend

# Copy only package files first (better caching)
COPY frontend/package*.json ./

# Clean + install (avoids broken dependency trees)
RUN rm -rf node_modules package-lock.json && npm install

# Copy source
COPY frontend/ ./

# Build React app
RUN npm run build


# ─────────────────────────────────────────────────────────
# Stage 2 — Production Node.js server
# ─────────────────────────────────────────────────────────
FROM node:18-alpine AS production

WORKDIR /app

# Install backend dependencies
COPY backend/package*.json ./backend/
RUN cd backend && npm install --omit=dev

# Copy backend source
COPY backend/ ./backend/

# Copy built frontend from Stage 1
COPY --from=frontend-builder /app/frontend/build ./frontend/build

# Environment variables
ENV NODE_ENV=production
ENV PORT=8080

# Install wget for healthcheck (important fix)
RUN apk add --no-cache wget

# Expose port
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
  CMD wget -qO- http://localhost:8080/api/health || exit 1

# Start server
CMD ["node", "backend/server.js"]