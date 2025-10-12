/**
 * @name Taint flow with conditional branch information
 * @description Tracks taint flow from input() to os.system() and reports conditional branches
 * @kind path-problem
 * @problem.severity warning
 * @id python/taint-flow-with-conditionals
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

/**
 * 노드가 속한 statement를 찾는 헬퍼 함수
 */
Stmt getEnclosingStmt(DataFlow::Node node) {
  exists(Expr e |
    e = node.asExpr() and
    result = e.getParentNode*()
  )
}

/**
 * 경로 노드가 조건문 분기 내부에 있는지 확인
 */
predicate inConditionalBranch(Flow::PathNode node, If ifStmt, string branchType, Expr condition) {
  exists(Stmt stmt |
    stmt = getEnclosingStmt(node.getNode())
    |
    // if 분기 (body)
    (ifStmt.getBody().contains(stmt) and 
     branchType = "조건: true" and 
     condition = ifStmt.getTest()) 
    or
    // elif 분기
    exists(If elifStmt, StmtList orelse |
      orelse = ifStmt.getOrelse() and
      orelse.getItem(0) = elifStmt and
      elifStmt.getBody().contains(stmt) and 
      branchType = "조건: true (elif)" and 
      condition = elifStmt.getTest()
    ) 
    or
    // else 분기
    exists(StmtList elseBody |
      elseBody = ifStmt.getOrelse() and
      not elseBody.getItem(0) instanceof If and
      elseBody.contains(stmt) and 
      branchType = "조건: false (else)" and 
      condition = ifStmt.getTest()
    )
  )
}

/**
 * 조건식을 더 자세하게 표현
 */
string describeCondition(Expr condition) {
  // Compare 표현식 (x > y, x == y 등)
  exists(Compare cmp |
    cmp = condition and
    result = cmp.getLeft().toString() + " " + cmp.getOp(0).getSymbol() + " " + cmp.getComparator(0).toString()
  )
  or
  // BoolExpr (and, or)
  exists(BoolExpr bool |
    bool = condition and
    result = concat(Expr sub | sub = bool.getASubExpression() | sub.toString(), " [bool] ")
  )
  or
  // UnaryExpr (not)
  exists(UnaryExpr unary |
    unary = condition and
    result = "[not] " + unary.getOperand().toString()
  )
  or
  // 기타 표현식
  not condition instanceof Compare and
  not condition instanceof BoolExpr and
  not condition instanceof UnaryExpr and
  result = condition.toString()
}

/**
 * 경로를 따라 조건문 정보 수집
 */
string describeConditionals(Flow::PathNode source, Flow::PathNode sink) {
  result = concat(Flow::PathNode node, If ifStmt, string branchType, Expr condition, int line, string condStr |
    Flow::flowPath(source, sink) and
    node = source.getASuccessor*() and
    inConditionalBranch(node, ifStmt, branchType, condition) and
    line = node.getNode().getLocation().getStartLine() and
    condStr = describeCondition(condition)
    |
    "\n  Line " + line.toString() + ": [" + branchType + "] " + condStr,
    "" order by line
  )
}

from Flow::PathNode source, Flow::PathNode sink
where Flow::flowPath(source, sink)
select sink.getNode(), source, sink,
  "Taint flow from input() to os.system()" + describeConditionals(source, sink)