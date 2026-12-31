"""Local protocol smoke check. Does not connect to a public tunnel."""
import asyncio
import json
from pathlib import Path
import sys
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client


async def main():
    params = StdioServerParameters(command=sys.executable,
                                   args=[str(Path(__file__).with_name('server.py').resolve())])
    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            await session.initialize()
            tools = (await session.list_tools()).tools
            assert {t.name for t in tools} == {'atlas_lab_status', 'atlas_lab_topology', 'atlas_last_validation'}
            for tool in tools:
                assert tool.annotations.readOnlyHint is True
                assert not tool.inputSchema.get('properties')
            for tool in tools:
                result = await session.call_tool(tool.name, {})
                assert not result.isError
                data = result.structuredContent or json.loads(result.content[0].text)
                print(tool.name, json.dumps(data, ensure_ascii=False))


if __name__ == '__main__':
    asyncio.run(main())
