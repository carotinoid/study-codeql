/**
 * @name User input -> os.system with all if-elif-else conditions (Python)
 * @description Find flows from input() -> os.system(...) and show the complete enclosing `if-elif-else` conditions.
 * @kind path-problem
 * @problem.severity error
 * @id python/example/user-input-to-os-system-with-all-conditions-final
 */

import python
import semmle.python.ApiGraphs
import semmle.python.dataflow.new.DataFlow
import semmle.python.dataflow.new.TaintTracking

module MyConfig implements DataFlow::ConfigSig {
  predicate isSource(DataFlow::Node source) {
    source = API::builtin("input").getACall().getReturn().asSource()
  }

  predicate isSink(DataFlow::Node sink) {
    sink = API::moduleImport("os").getMember("system").getACall().getParameter(0).asSink()
  }
}

module Flow = TaintTracking::Global<MyConfig>;
import Flow::PathGraph

string getConditionForIf(AstNode node, If ifStmt) {
  // node가 ifStmt의 참(then) 블록에 포함될 경우
  if ifStmt.getBody().contains(node)
  then result = "If-True: " + ifStmt.getTest().toString()
  // node가 ifStmt의 거짓(else/elif) 블록에 포함될 경우
  else if ifStmt.getOrelse().contains(node)
  then result = "If-False: " + ifStmt.getTest().toString()
  else result = ""
}

string getConditionsString(Flow::PathNode pnode) {
  result =
    concat(string cond, int line |
      // `pnode`의 위치와 동일한 위치를 갖는 `AstNode`인 `node`를 찾습니다.
      exists(If ifStmt, AstNode node |
        node.getLocation() = pnode.getNode().getLocation() and
        // 이제 `node`는 확실한 `AstNode` 타입이므로 안전하게 사용할 수 있습니다.
        ifStmt.contains(node) and
        line = ifStmt.getLocation().getStartLine() and
        cond = getConditionForIf(node, ifStmt)
      )
      | cond order by line, " and "
    )
}

from Flow::PathNode source, Flow::PathNode sink, string conditions
where
  Flow::flowPath(source, sink) and
  conditions = getConditionsString(sink) 
  // not conditions = ""
select sink.getNode(), source, sink, "User input flows to os.system() under conditions: " + conditions