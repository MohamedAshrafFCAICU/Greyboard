# ============================================
# Stage 1: Build the .NET application
# ============================================
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build

WORKDIR /src

# Copy solution and project files first for better layer caching
COPY FCAI.Greyboard.sln ./
COPY FCAI.Greyboard.API/FCAI.Greyboard.API.csproj FCAI.Greyboard.API/
COPY FCAI.Greyboard.Application/FCAI.Greyboard.Application.csproj FCAI.Greyboard.Application/
COPY FCAI.Greyboard.Application.Abstraction/FCAI.Greyboard.Application.Abstraction.csproj FCAI.Greyboard.Application.Abstraction/
COPY FCAI.Greyboard.Domain/FCAI.Greyboard.Domain.csproj FCAI.Greyboard.Domain/
COPY FCAI.Greyboard.Infrastructure/FCAI.Greyboard.Infrastructure.csproj FCAI.Greyboard.Infrastructure/
COPY FCAI.Greyboard.Infrastructure.Persistence/FCAI.Greyboard.Infrastructure.Persistence.csproj FCAI.Greyboard.Infrastructure.Persistence/
COPY FCAI.Greyboard.DI/FCAI.Greyboard.DI.csproj FCAI.Greyboard.DI/
COPY FCAI.Greyboard.Database/FCAI.Greyboard.Database.sqlproj FCAI.Greyboard.Database/

# Restore NuGet packages
RUN dotnet restore FCAI.Greyboard.API/FCAI.Greyboard.API.csproj

# Copy remaining source code
COPY FCAI.Greyboard.API/ FCAI.Greyboard.API/
COPY FCAI.Greyboard.Application/ FCAI.Greyboard.Application/
COPY FCAI.Greyboard.Application.Abstraction/ FCAI.Greyboard.Application.Abstraction/
COPY FCAI.Greyboard.Domain/ FCAI.Greyboard.Domain/
COPY FCAI.Greyboard.Infrastructure/ FCAI.Greyboard.Infrastructure/
COPY FCAI.Greyboard.Infrastructure.Persistence/ FCAI.Greyboard.Infrastructure.Persistence/
COPY FCAI.Greyboard.DI/ FCAI.Greyboard.DI/

# Copy database seeds
COPY FCAI.Greyboard.Database/Seeds/ FCAI.Greyboard.Database/Seeds/

# Publish the application
RUN dotnet publish FCAI.Greyboard.API/FCAI.Greyboard.API.csproj \
    -c Release \
    -o /app/publish \
    --no-restore

# Copy seeds to publish output
RUN cp -r FCAI.Greyboard.Database/Seeds /app/publish/Seeds

# ============================================
# Stage 2: Runtime
# ============================================
FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime

WORKDIR /app

# Create directories for uploads and violation captures
RUN mkdir -p /app/wwwroot/uploads/temp \
    && mkdir -p /app/violation_captures

# Copy published app from build stage
COPY --from=build /app/publish .

# Set environment variables
ENV ASPNETCORE_ENVIRONMENT=Production
ENV ASPNETCORE_URLS=http://+:8080

# Expose port
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Start the application
ENTRYPOINT ["dotnet", "FCAI.Greyboard.API.dll"]
