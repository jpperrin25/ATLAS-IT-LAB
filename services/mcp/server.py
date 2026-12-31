"""Private MCP stdio endpoint: three fixed read-only tools, no remote command executor."""
from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations
from atlas_status import status, topology, last_validation

mcp = FastMCP("ATLAS IT LAB - read-only observer")
readonly = ToolAnnotations(readOnlyHint=True, destructiveHint=False, idempotentHint=True, openWorldHint=False)


@mcp.tool(annotations=readonly)
def atlas_lab_status() -> dict:
    """Live power state and SSH public host identity for the five dedicated ATLAS VMs only."""
    return status()


@mcp.tool(annotations=readonly)
def atlas_lab_topology() -> dict:
    """Return the versioned personal lab network layout and allowed flows."""
    return topology()


@mcp.tool(annotations=readonly)
def atlas_last_validation() -> dict:
    """Return the last dated, historical lab validation summary; never a live health claim."""
    return last_validation()


if __name__ == "__main__":
    mcp.run(transport="stdio")
