import os
from typing import Optional, Dict, Any, List
from dotenv import load_dotenv
import json
import asyncpg
import subprocess

load_dotenv()

class Database:
    def __init__(self):
        self.host = os.getenv('DB_HOST', 'localhost')
        self.port = int(os.getenv('DB_PORT', '5432'))
        self.database = os.getenv('DB_NAME', 'rag')
        self.user = os.getenv('DB_USER', 'postgres')
        self.password = os.getenv('DB_PASSWORD', 'postgres')
        self._pool = None

    def _get_connection_string(self):
        return f"postgresql://{self.user}:{self.password}@{self.host}:{self.port}/{self.database}"

    async def get_pool(self):
        """Get or create the connection pool"""
        if self._pool is None:
            self._pool = await asyncpg.create_pool(
                host=self.host,
                port=self.port,
                database=self.database,
                user=self.user,
                password=self.password,
                min_size=1,
                max_size=10
            )
        return self._pool

    async def close(self):
        """Close the connection pool"""
        if self._pool:
            await self._pool.close()
            self._pool = None

    async def execute_query(self, query: str, params: List[Any] = None) -> List[Dict[str, Any]]:
        """Execute a query using proper async database connection"""
        try:
            pool = await self.get_pool()
            async with pool.acquire() as conn:
                if params:
                    result = await conn.fetch(query, *params)
                else:
                    result = await conn.fetch(query)
                
                # Convert to list of dicts
                return [dict(row) for row in result]
        except Exception as e:
            raise Exception(f"Database connection error: {str(e)}")

    async def execute_stored_procedure(self, procedure_name: str, *args) -> Any:
        """Execute a stored procedure"""
        try:
            pool = await self.get_pool()
            async with pool.acquire() as conn:
                # Build the function call with proper parameterization
                if args:
                    # Use parameterized query for proper JSONB handling
                    placeholders = ', '.join([f'${i+1}' for i in range(len(args))])
                    query = f"SELECT {procedure_name}({placeholders})"
                    result = await conn.fetchval(query, *args)
                else:
                    query = f"SELECT {procedure_name}()"
                    result = await conn.fetchval(query)
                
                return result
        except Exception as e:
            raise Exception(f"Stored procedure error: {str(e)}")

    async def fetch_stored_procedure(self, procedure_name: str, *args) -> List[Dict[str, Any]]:
        """Fetch results from a stored procedure"""
        try:
            pool = await self.get_pool()
            async with pool.acquire() as conn:
                # Build the function call with proper parameterization
                if args:
                    # Use parameterized query for proper JSONB handling
                    placeholders = ', '.join([f'${i+1}' for i in range(len(args))])
                    query = f"SELECT * FROM {procedure_name}({placeholders})"
                    result = await conn.fetch(query, *args)
                else:
                    query = f"SELECT * FROM {procedure_name}()"
                    result = await conn.fetch(query)
                
                return [dict(row) for row in result]
        except Exception as e:
            raise Exception(f"Stored procedure error: {str(e)}")

# Global database instance
db = Database()

async def get_db():
    """Dependency to get database instance"""
    return db 