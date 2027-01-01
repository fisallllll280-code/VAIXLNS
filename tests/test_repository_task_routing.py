import json
import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CATALOG_PATH = ROOT / "registry" / "repository-task-routing.v1.json"
AGENT_REGISTRY_PATH = ROOT / "registry" / "agent_registry.v1.json"


class RepositoryTaskRoutingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.catalog = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
        cls.agent_registry = json.loads(AGENT_REGISTRY_PATH.read_text(encoding="utf-8"))

    def test_catalog_schema_and_unique_ids(self):
        self.assertEqual(self.catalog["schema"], "VAIXLNS.RepositoryTaskRouting.v1")
        repositories = self.catalog["repositories"]
        tasks = self.catalog["tasks"]
        self.assertEqual(len({item["repository"] for item in repositories}), len(repositories))
        self.assertEqual(len({item["task_id"] for item in tasks}), len(tasks))

    def test_every_route_uses_registered_agents_and_repositories(self):
        known_agents = {item["agent_id"] for item in self.agent_registry["agents"]}
        known_repositories = {item["repository"] for item in self.catalog["repositories"]}

        for task in self.catalog["tasks"]:
            self.assertTrue(task["agent_ids"])
            self.assertTrue(task["repository_targets"])
            self.assertTrue(set(task["agent_ids"]).issubset(known_agents))
            self.assertTrue(set(task["repository_targets"]).issubset(known_repositories))

    def test_revisions_are_pinned_and_workflows_are_repository_owned(self):
        for repository in self.catalog["repositories"]:
            self.assertRegex(repository["pinned_sha"], re.compile(r"^[0-9a-f]{40}$"))
            workflow = repository["ci"]["workflow_file"]
            self.assertTrue(workflow.startswith(".github/workflows/"))
            self.assertRegex(workflow, re.compile(r"\.ya?ml$"))
            self.assertIsInstance(repository["ci"]["workflow_dispatch"], bool)

    def test_unverified_naxlns_identity_never_activates_live_federation(self):
        repository = next(
            item for item in self.catalog["repositories"]
            if item["repository"] == "fisallllll280-code/NAXLNS"
        )
        self.assertEqual(repository["identity_state"], "IDENTITY_UNVERIFIED")
        self.assertEqual(repository["activation_state"], "CI_ONLY_NO_LIVE_FEDERATION")
        self.assertIn("live VLNS activation", repository["blocked"])

    def test_nexent_remains_independent(self):
        repository = next(
            item for item in self.catalog["repositories"]
            if item["repository"] == "fisallllll280-code/NEXENT"
        )
        self.assertEqual(repository["system"], "NEXENT")
        self.assertIn("independent", repository["boundary"].lower())

    def test_unified_runtime_failure_is_not_hidden(self):
        repository = next(
            item for item in self.catalog["repositories"]
            if item["repository"] == "fisallllll280-code/VAIXLNS-unified"
        )
        self.assertEqual(repository["ci"]["latest_evidence"]["conclusion"], "failure")
        self.assertEqual(repository["dispatch_policy"], "HOLD_UNTIL_CI_REPAIRED")
        self.assertFalse(repository["ci"]["workflow_dispatch"])

    def test_only_explicit_manual_workflows_are_dispatchable(self):
        dispatchable = {
            item["repository"]
            for item in self.catalog["repositories"]
            if item["ci"]["workflow_dispatch"]
        }
        self.assertIn("fisallllll280-code/VAIXLNS", dispatchable)
        self.assertIn("fisallllll280-code/VX-runtime", dispatchable)
        self.assertIn("fisallllll280-code/vaixlns-csd-kernel", dispatchable)
        self.assertIn("fisallllll280-code/NAXLNS", dispatchable)
        self.assertNotIn("fisallllll280-code/VAIXLNS-unified", dispatchable)
        self.assertNotIn("fisallllll280-code/NEXENT", dispatchable)
        self.assertNotIn("fisallllll280-code/vx-agents-fabric", dispatchable)

    def test_execution_defaults_to_plan_and_requires_confirmation(self):
        contract = self.catalog["execution_contract"]
        self.assertEqual(contract["default_action"], "List")
        self.assertIn("-ConfirmExecution", contract["dispatch_requires"])
        self.assertIn("pinned_sha", contract["dispatch_behavior"])

    def test_candidate_agent_fabric_is_not_canonicalized(self):
        repository = next(
            item for item in self.catalog["repositories"]
            if item["repository"] == "fisallllll280-code/vx-agents-fabric"
        )
        self.assertEqual(repository["activation_state"], "FEATURE_IMPLEMENTATION_NOT_ADMITTED")
        self.assertIn("canonical agent registration without admission", repository["blocked"])

    def test_cli_is_plan_first_and_requires_explicit_dispatch_confirmation(self):
        script = (ROOT / "scripts" / "vaixlns-task.ps1").read_text(encoding="utf-8")
        self.assertIn('[string]$Action = "List"', script)
        self.assertIn("if (-not $ConfirmExecution)", script)
        self.assertIn("& gh workflow run", script)

    def test_cli_fails_closed_when_pinned_revision_changes(self):
        script = (ROOT / "scripts" / "vaixlns-task.ps1").read_text(encoding="utf-8")
        self.assertIn("$ActualSha -ne $Target.pinned_sha", script)
        self.assertIn("No workflow was started", script)


if __name__ == "__main__":
    unittest.main()
