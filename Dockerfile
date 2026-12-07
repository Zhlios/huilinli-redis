FROM redis:7.2-alpine

USER root
COPY --chmod=755 scripts/ /usr/local/bin/
RUN mkdir -p /run/huilinli-redis && chown redis:redis /run/huilinli-redis

ENV PORT=6379 REDIS_MAXMEMORY=128mb
WORKDIR /data
EXPOSE 6379
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 CMD ["redis-healthcheck.sh"]
ENTRYPOINT ["huilinli-redis-entrypoint.sh"]
