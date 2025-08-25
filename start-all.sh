#!/bin/bash

# Function to show usage
show_usage() {
    echo "Usage: $0 [start|stop|restart|status]"
    echo "  start   - Start database and API (default)"
    echo "  stop    - Stop database and API"
    echo "  restart - Restart database and API"
    echo "  status  - Show status of containers and API"
}

# Function to stop everything
stop_all() {
    echo "Stopping Database and API..."
    
    # Kill the API process
    pkill -f "uvicorn app.main:app" 2>/dev/null || true
    
    # Stop docker containers
    cd infrastructure
    docker-compose down
    cd ..
    
    echo "All services stopped."
}

# Function to show status
show_status() {
    echo "=== Container Status ==="
    cd infrastructure
    docker-compose ps
    cd ..
    
    echo -e "\n=== API Status ==="
    if pgrep -f "uvicorn app.main:app" > /dev/null; then
        echo "API is running"
        curl -s http://localhost:4000/health 2>/dev/null || echo "API not responding"
    else
        echo "API is not running"
    fi
}

# Check command line argument
case "${1:-start}" in
    start)
        echo "Starting Database"
        ;;
    stop)
        stop_all
        exit 0
        ;;
    restart)
        echo "Restarting Database and API..."
        stop_all
        sleep 2
        echo "Starting Database"
        ;;
    status)
        show_status
        exit 0
        ;;
    *)
        show_usage
        exit 1
        ;;
esac

# Start the database
echo "Starting PostgreSQL database and pgAdmin..."
cd infrastructure
docker-compose up -d postgres pgadmin

# Wait for database to be ready
echo "Waiting for database to be ready..."
sleep 10

# Start the API
echo "Starting Database API..."
cd ../api
source ../.venv/bin/activate
nohup python -m uvicorn app.main:app --host 127.0.0.1 --port 4000 > api.log 2>&1 &
echo "API started in background on port 4000"

echo "Database and API are running!"
echo "Database: http://localhost:5432"
echo "PgAdmin: http://localhost:8080"
echo "API: http://localhost:4000"
echo "API Docs: http://localhost:4000/docs"
echo "API logs: tail -f api.log" 