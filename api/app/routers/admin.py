from fastapi import APIRouter, Depends, HTTPException
from typing import Dict, Any
from ..models import APIResponse
from ..database import get_db, Database
import subprocess
import os

router = APIRouter()

@router.post("/init-database", response_model=APIResponse)
async def initialize_database(db: Database = Depends(get_db)):
    """Initialize database schema and stored procedures"""
    try:
        # Get the path to the infrastructure directory
        current_dir = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
        infrastructure_dir = os.path.join(current_dir, "infrastructure")
        
        # Check if infrastructure directory exists
        if not os.path.exists(infrastructure_dir):
            raise Exception(f"Infrastructure directory not found: {infrastructure_dir}")
        
        # Change to infrastructure directory and run initialization
        init_commands = [
            # Basic initialization
            "\\i init.sql",
            "\\i init-rag.sql", 
            "\\i schema.sql",
            "\\i init-stored-procedures.sql"
        ]
        
        results = []
        for cmd in init_commands:
            try:
                # Change to infrastructure directory before running command
                os.chdir(infrastructure_dir)
                result = await db.execute_query(cmd)
                results.append({"command": cmd, "status": "success", "result": result})
            except Exception as e:
                results.append({"command": cmd, "status": "error", "error": str(e)})
        
        # Check if any commands failed
        failed_commands = [r for r in results if r["status"] == "error"]
        
        if failed_commands:
            return APIResponse(
                success=False,
                message="Database initialization completed with errors",
                data={"results": results, "failed_commands": failed_commands}
            )
        
        return APIResponse(
            success=True,
            message="Database initialized successfully",
            data={"results": results}
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error initializing database: {str(e)}")

@router.get("/database-status", response_model=APIResponse)
async def get_database_status(db: Database = Depends(get_db)):
    """Get database status and schema information"""
    try:
        # Check if tables exist
        tables_query = """
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public' 
        ORDER BY table_name
        """
        
        # Check if stored procedures exist
        procedures_query = """
        SELECT routine_name 
        FROM information_schema.routines 
        WHERE routine_schema = 'public' 
        AND routine_type = 'FUNCTION'
        ORDER BY routine_name
        """
        
        # Check if pgvector extension is installed
        extension_query = """
        SELECT extname 
        FROM pg_extension 
        WHERE extname = 'vector'
        """
        
        tables_result = await db.execute_query(tables_query)
        procedures_result = await db.execute_query(procedures_query)
        extension_result = await db.execute_query(extension_query)
        
        # Parse the results from psql output
        tables = []
        if tables_result and tables_result[0]["result"]:
            # Parse the table names from psql output
            lines = tables_result[0]["result"].strip().split('\n')
            for line in lines:
                if line.strip() and not line.startswith('(') and not line.startswith('---'):
                    tables.append(line.strip())
        
        procedures = []
        if procedures_result and procedures_result[0]["result"]:
            # Parse the procedure names from psql output
            lines = procedures_result[0]["result"].strip().split('\n')
            for line in lines:
                if line.strip() and not line.startswith('(') and not line.startswith('---'):
                    procedures.append(line.strip())
        
        pgvector_installed = False
        if extension_result and extension_result[0]["result"]:
            pgvector_installed = "vector" in extension_result[0]["result"]
        
        return APIResponse(
            success=True,
            message="Database status retrieved",
            data={
                "tables": tables,
                "procedures": procedures,
                "pgvector_installed": pgvector_installed
            }
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error getting database status: {str(e)}")

@router.post("/reset-database", response_model=APIResponse)
async def reset_database(db: Database = Depends(get_db)):
    """Reset database by dropping all tables and reinitializing"""
    try:
        # Drop all tables (this will also drop stored procedures)
        drop_query = """
        DO $$ 
        DECLARE 
            r RECORD;
        BEGIN
            FOR r IN (SELECT tablename FROM pg_tables WHERE schemaname = 'public') LOOP
                EXECUTE 'DROP TABLE IF EXISTS ' || quote_ident(r.tablename) || ' CASCADE';
            END LOOP;
        END $$;
        """
        
        await db.execute_query(drop_query)
        
        # Reinitialize the database
        init_response = await initialize_database(db)
        
        return APIResponse(
            success=True,
            message="Database reset and reinitialized successfully",
            data={"initialization_result": init_response.dict()}
        )
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error resetting database: {str(e)}") 